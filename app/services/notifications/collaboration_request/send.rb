module Notifications
  module CollaborationRequest
    class Send
      def self.call(collaboration_request, action:)
        new(collaboration_request, action).call
      end

      def initialize(collaboration_request, action)
        @collaboration_request = collaboration_request
        @action = action
      end

      def call
        return unless should_send_notification?

        recipient = determine_recipient
        return unless recipient

        create_notification(recipient)
        send_email_notification(recipient) if should_send_email?
        send_push_notification(recipient) if should_send_push?
      end

      private

      attr_reader :collaboration_request, :action

      def should_send_notification?
        return false unless collaboration_request.present?
        return false if UserBlock.blocking?(recipient_id, sender_id)

        true
      end

      def determine_recipient
        case action
        when "Created"
          collaboration_request.author # Article author receives notification
        when "Accepted", "Rejected"
          collaboration_request.requester # Requester receives response notification
        end
      end

      def sender_id
        case action
        when "Created"
          collaboration_request.requester_id
        when "Accepted", "Rejected"
          collaboration_request.author.id
        end
      end

      def recipient_id
        determine_recipient&.id
      end

      def create_notification(recipient)
        json_data = {
          collaboration_request: collaboration_request_data,
          requester: user_data(collaboration_request.requester),
          article: article_data(collaboration_request.article),
          author: user_data(collaboration_request.author)
        }

        Notification.create!(
          user_id: recipient.id,
          notifiable: collaboration_request,
          subforem_id: collaboration_request.subforem_id,
          action: action,
          json_data: json_data
        )
      end

      def send_email_notification(recipient)
        return unless recipient.email.present?
        return unless should_receive_email_notifications?(recipient)

        CollaborationRequests::SendEmailWorker.perform_async(
          collaboration_request.id,
          action
        )
      end

      def send_push_notification(recipient)
        return unless should_receive_push_notifications?(recipient)

        title = push_notification_title
        body = push_notification_body
        payload = { collaboration_request_id: collaboration_request.id, action: action }

        PushNotifications::Send.call(
          user_ids: [recipient.id],
          title: title,
          body: body,
          payload: payload
        )
      end

      def should_send_email?
        action == "Created" # Only send email for new requests
      end

      def should_send_push?
        true # Send push notifications for all actions
      end

      def should_receive_email_notifications?(recipient)
        # Check user's email notification preferences
        recipient.notification_setting&.email_mention_notifications?
      end

      def should_receive_push_notifications?(recipient)
        # Check user's push notification preferences
        recipient.notification_setting&.mobile_comment_notifications?
      end

      def push_notification_title
        case action
        when "Created"
          "New Collaboration Request"
        when "Accepted"
          "Collaboration Request Accepted"
        when "Rejected"
          "Collaboration Request Declined"
        end
      end

      def push_notification_body
        case action
        when "Created"
          "#{collaboration_request.requester.name} wants to collaborate on \"#{collaboration_request.article.title}\""
        when "Accepted"
          "#{collaboration_request.author.name} accepted your collaboration request for \"#{collaboration_request.article.title}\""
        when "Rejected"
          "#{collaboration_request.author.name} declined your collaboration request for \"#{collaboration_request.article.title}\""
        end
      end

      def collaboration_request_data
        {
          id: collaboration_request.id,
          status: collaboration_request.status,
          message: collaboration_request.message,
          expires_at: collaboration_request.expires_at,
          created_at: collaboration_request.created_at
        }
      end

      def user_data(user)
        Notifications.user_data(user)
      end

      def article_data(article)
        Notifications.article_data(article)
      end
    end
  end
end
