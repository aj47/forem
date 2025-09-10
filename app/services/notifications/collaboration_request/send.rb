module Notifications
  module CollaborationRequest
    class Send
      delegate :user_data, to: Notifications
      delegate :article_data, to: Notifications

      def self.call(...)
        new(...).call
      end

      def initialize(collaboration_request, event)
        @collaboration_request = collaboration_request
        @event = event # one of: "created", "accepted", "rejected", "expired"
      end

      def call
        target_user_id = case event
                         when "created" then collaboration_request.recipient_id
                         else collaboration_request.requester_id
                         end

        Notification.create(
          user_id: target_user_id,
          notifiable: collaboration_request,
          subforem_id: collaboration_request.article.subforem_id,
          action: action_key,
          json_data: json_payload
        )
      end

      private

      attr_reader :collaboration_request, :event

      def action_key
        "CollaborationRequest::#{event.camelize}"
      end

      def json_payload
        {
          user: user_data(actor_user),
          article: article_data(collaboration_request.article),
          collaboration_request: {
            id: collaboration_request.id,
            status: collaboration_request.status,
            message: collaboration_request.message
          }
        }
      end

      def actor_user
        event == "created" ? collaboration_request.requester : collaboration_request.recipient
      end
    end
  end
end

