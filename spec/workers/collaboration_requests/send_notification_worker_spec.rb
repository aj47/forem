require "rails_helper"

RSpec.describe CollaborationRequests::SendNotificationWorker, type: :worker do
  include_context "with Sidekiq testing"

  let(:requester) { create(:user) }
  let(:author) { create(:user) }
  let(:article) { create(:article, user: author, published: true) }
  let(:collaboration_request) { create(:collaboration_request, requester: requester, article: article) }

  describe "#perform" do
    it "calls the notification service" do
      expect(Notifications::CollaborationRequest::Send).to receive(:call)
        .with(collaboration_request, action: "Created")
      
      described_class.new.perform(collaboration_request.id)
    end

    it "handles missing collaboration request gracefully" do
      expect(Notifications::CollaborationRequest::Send).not_to receive(:call)
      
      described_class.new.perform(999999)
    end

    it "is enqueued with correct queue and retry settings" do
      expect(described_class.sidekiq_options["queue"]).to eq("medium_priority")
      expect(described_class.sidekiq_options["retry"]).to eq(10)
    end
  end

  describe "integration" do
    it "is triggered when collaboration request is created" do
      expect {
        create(:collaboration_request, requester: requester, article: article)
      }.to change(described_class.jobs, :size).by(1)
    end
  end
end
