class Zakat::RefreshJob < ApplicationJob
  queue_as :scheduled

  PENDING_FOR = 5.minutes
  COALESCE_FOR = 5.seconds
  # Coalesce requests while a check is queued. A job whose reservation expired
  # can only release its own token, even if another check has queued in its place.
  RELEASE_PENDING = <<~LUA.freeze
    if redis.call('GET', KEYS[1]) == ARGV[1] then
      return redis.call('DEL', KEYS[1])
    end
  LUA

  def self.enqueue_for_account(account)
    ActiveRecord.after_all_transactions_commit do
      # Scope the JSONB filter to family users so the user_id index can narrow the candidates.
      reviews = ZakatReview.saved_estimates.where(user: account.family.users).including_account(account.id).includes(:user)
      enqueued_users = Set.new
      reviews.find_each do |review|
        next if enqueued_users.include?(review.user_id) || !review.account_ids.include?(account.id)

        review.authorized_accounts(review.user)
        enqueue_for(review.user)
        enqueued_users.add(review.user_id)
      rescue ActiveRecord::RecordNotFound
        next
      rescue StandardError => error
        report_error(error, "Could not queue a Zakat refresh after account sync", user: review.user)
      end
    rescue StandardError => error
      report_error(error, "Could not queue a Zakat refresh after account sync")
    end
  end

  def self.enqueue_for(user)
    token = SecureRandom.uuid
    acquired = Sidekiq.redis { |redis| redis.set(pending_key(user), token, nx: true, ex: PENDING_FOR.to_i) }
    return unless acquired

    queued = set(wait: COALESCE_FOR).perform_later(user, token)
  ensure
    release_pending(user, token) if acquired && !queued
  end

  def self.pending_key(user)
    "zakat:refresh:pending:#{user.id}"
  end

  def self.release_pending(user, token)
    return unless token

    Sidekiq.redis { |redis| redis.call("EVAL", RELEASE_PENDING, 1, pending_key(user), token) }
  end

  def self.report_error(error, message, user: nil)
    DebugLogEntry.capture(category: "zakat", level: "error", source: name,
      message: "#{message} (#{error.class.name})", user: user)
  end

  def perform(user = nil, token = nil)
    if user
      # A sync that commits after this job starts must be able to queue another run.
      self.class.release_pending(user, token)
      ZakatReview.saved_estimates.where(user: user).find_each do |review|
        review.refresh_status!(user)
      rescue ActiveRecord::RecordNotFound
        next
      rescue StandardError => error
        self.class.report_error(error, "Could not refresh a saved Zakat estimate", user: user)
      end
    else
      User.where(id: ZakatReview.saved_estimates.select(:user_id)).find_each do |owner|
        self.class.enqueue_for(owner)
      rescue StandardError => error
        self.class.report_error(error, "Could not queue a daily Zakat refresh", user: owner)
      end
    end
  end
end
