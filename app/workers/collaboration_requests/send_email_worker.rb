module CollaborationRequests
  class SendEmailWorker
    include Sidekiq::Job

    sidekiq_options queue: :mailers, retry: 10

    def perform(collaboration_request_id, action)
      collaboration_request = CollaborationRequest.find_by(id: collaboration_request_id)
      return unless collaboration_request

      recipient = determine_recipient(collaboration_request, action)
      return unless recipient&.email.present?

      # Rate limit email sending to prevent spam
      return if RateLimitChecker.new.limit_by_email_recipient_address(recipient.email)

      case action
      when "Created"
        NotifyMailer.with(collaboration_request: collaboration_request)
                   .collaboration_request_email
                   .deliver_now
      when "Accepted"
        NotifyMailer.with(collaboration_request: collaboration_request)
                   .collaboration_request_accepted_email
                   .deliver_now
      when "Rejected"
        NotifyMailer.with(collaboration_request: collaboration_request)
                   .collaboration_request_rejected_email
                   .deliver_now
      end
    end

    private

    def determine_recipient(collaboration_request, action)
      case action
      when "Created"
        collaboration_request.author
      when "Accepted", "Rejected"
        collaboration_request.requester
      end
    end
  end
end
