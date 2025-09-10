require "rails_helper"

RSpec.describe Notifications::CollaborationRequest::Send, type: :service do
  let(:requester) { create(:user) }
  let(:author) { create(:user) }
  let(:article) { create(:article, user: author, published: true) }
  let(:collaboration_request) { create(:collaboration_request, requester: requester, article: article) }

  describe ".call" do
    context "when action is Created" do
      it "creates notification for article author" do
        expect {
          described_class.call(collaboration_request, action: "Created")
        }.to change(Notification, :count).by(1)

        notification = Notification.last
        expect(notification.user).to eq(author)
        expect(notification.notifiable).to eq(collaboration_request)
        expect(notification.action).to eq("Created")
      end

      it "sets correct notification data" do
        described_class.call(collaboration_request, action: "Created")
        
        notification = Notification.last
        expect(notification.json_data["collaboration_request"]["requester_name"]).to eq(requester.name)
        expect(notification.json_data["collaboration_request"]["article_title"]).to eq(article.title)
        expect(notification.json_data["collaboration_request"]["message"]).to eq(collaboration_request.message)
      end

      it "enqueues email worker" do
        expect {
          described_class.call(collaboration_request, action: "Created")
        }.to change(CollaborationRequests::SendEmailWorker.jobs, :size).by(1)
      end
    end

    context "when action is Accepted" do
      it "creates notification for requester" do
        expect {
          described_class.call(collaboration_request, action: "Accepted")
        }.to change(Notification, :count).by(1)

        notification = Notification.last
        expect(notification.user).to eq(requester)
        expect(notification.notifiable).to eq(collaboration_request)
        expect(notification.action).to eq("Accepted")
      end

      it "enqueues email worker" do
        expect {
          described_class.call(collaboration_request, action: "Accepted")
        }.to change(CollaborationRequests::SendEmailWorker.jobs, :size).by(1)
      end
    end

    context "when action is Rejected" do
      it "creates notification for requester" do
        expect {
          described_class.call(collaboration_request, action: "Rejected")
        }.to change(Notification, :count).by(1)

        notification = Notification.last
        expect(notification.user).to eq(requester)
        expect(notification.action).to eq("Rejected")
      end
    end

    context "when recipient has notifications disabled" do
      before do
        author.notification_setting.update!(
          collaboration_request: false
        )
      end

      it "does not create notification" do
        expect {
          described_class.call(collaboration_request, action: "Created")
        }.not_to change(Notification, :count)
      end

      it "still enqueues email worker" do
        expect {
          described_class.call(collaboration_request, action: "Created")
        }.to change(CollaborationRequests::SendEmailWorker.jobs, :size).by(1)
      end
    end

    context "when recipient has email notifications disabled" do
      before do
        author.notification_setting.update!(
          email_collaboration_request: false
        )
      end

      it "creates notification but does not enqueue email" do
        expect {
          described_class.call(collaboration_request, action: "Created")
        }.to change(Notification, :count).by(1)
          .and not_change(CollaborationRequests::SendEmailWorker.jobs, :size)
      end
    end

    context "when user is suspended" do
      before { requester.add_role(:suspended) }

      it "does not create notification" do
        expect {
          described_class.call(collaboration_request, action: "Created")
        }.not_to change(Notification, :count)
      end
    end

    context "when collaboration request is deleted" do
      before { collaboration_request.destroy }

      it "does not create notification" do
        expect {
          described_class.call(collaboration_request, action: "Created")
        }.not_to change(Notification, :count)
      end
    end
  end

  describe "private methods" do
    let(:service) { described_class.new(collaboration_request, action: "Created") }

    describe "#recipient_for_action" do
      it "returns author for Created action" do
        expect(service.send(:recipient_for_action, "Created")).to eq(author)
      end

      it "returns requester for Accepted action" do
        expect(service.send(:recipient_for_action, "Accepted")).to eq(requester)
      end

      it "returns requester for Rejected action" do
        expect(service.send(:recipient_for_action, "Rejected")).to eq(requester)
      end
    end

    describe "#should_send_notification?" do
      it "returns true when recipient allows notifications" do
        expect(service.send(:should_send_notification?, author)).to be true
      end

      it "returns false when recipient disables notifications" do
        author.notification_setting.update!(collaboration_request: false)
        expect(service.send(:should_send_notification?, author)).to be false
      end

      it "returns false when requester is suspended" do
        requester.add_role(:suspended)
        expect(service.send(:should_send_notification?, author)).to be false
      end
    end

    describe "#should_send_email?" do
      it "returns true when recipient allows email notifications" do
        expect(service.send(:should_send_email?, author)).to be true
      end

      it "returns false when recipient disables email notifications" do
        author.notification_setting.update!(email_collaboration_request: false)
        expect(service.send(:should_send_email?, author)).to be false
      end
    end
  end
end
