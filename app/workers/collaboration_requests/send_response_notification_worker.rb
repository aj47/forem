module CollaborationRequests
  class SendResponseNotificationWorker
    include Sidekiq::Job

    sidekiq_options queue: :medium_priority, retry: 10

    def perform(collaboration_request_id)
      collaboration_request = CollaborationRequest.find_by(id: collaboration_request_id)
      return unless collaboration_request

      action = collaboration_request.accepted? ? "Accepted" : "Rejected"
      Notifications::CollaborationRequest::Send.call(collaboration_request, action: action)
    end
  end
end
