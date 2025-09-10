module Notifications
  class CollaborationRequestWorker
    include Sidekiq::Job
    sidekiq_options queue: :low_priority, retry: 10

    def perform(collaboration_request_id, event)
      cr = ::CollaborationRequest.find_by(id: collaboration_request_id)
      return unless cr

      Notifications::CollaborationRequest::Send.call(cr, event)
    end
  end
end

