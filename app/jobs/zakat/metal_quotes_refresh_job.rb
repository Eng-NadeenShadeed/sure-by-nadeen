class Zakat::MetalQuotesRefreshJob < ApplicationJob
  queue_as :scheduled

  def perform
    ZakatReview::MetalQuote.refresh_storage
  end
end
