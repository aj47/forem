module CollaborationRequests
  class SendEmailNotificationWorker
    include Sidekiq::Job
    sidekiq_options queue: :default, retry: 10

    def perform(collaboration_request_id, event)
      cr = ::CollaborationRequest.find_by(id: collaboration_request_id)
      return unless cr

      case event
      when "created"
        NotifyMailer.with(collaboration_request: cr).collaboration_request_created_email.deliver_now
      when "accepted"
        NotifyMailer.with(collaboration_request: cr).collaboration_request_accepted_email.deliver_now
      when "rejected"
        NotifyMailer.with(collaboration_request: cr).collaboration_request_rejected_email.deliver_now
      when "expired"
        # Optional future handling
      end
    end
  end
end

