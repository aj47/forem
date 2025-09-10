require "rails_helper"

RSpec.describe CollaborationRequests::SendEmailWorker, type: :worker do
  include_context "with Sidekiq testing"

  let(:requester) { create(:user) }
  let(:author) { create(:user) }
  let(:article) { create(:article, user: author, published: true) }
  let(:collaboration_request) { create(:collaboration_request, requester: requester, article: article) }

  describe "#perform" do
    context "when action is Created" do
      it "sends collaboration request email to author" do
        expect(NotifyMailer).to receive(:with)
          .with(collaboration_request: collaboration_request)
          .and_return(double(collaboration_request_email: double(deliver_now: true)))
        
        described_class.new.perform(collaboration_request.id, "Created")
      end
    end

    context "when action is Accepted" do
      it "sends accepted email to requester" do
        expect(NotifyMailer).to receive(:with)
          .with(collaboration_request: collaboration_request)
          .and_return(double(collaboration_request_accepted_email: double(deliver_now: true)))
        
        described_class.new.perform(collaboration_request.id, "Accepted")
      end
    end

    context "when action is Rejected" do
      it "sends rejected email to requester" do
        expect(NotifyMailer).to receive(:with)
          .with(collaboration_request: collaboration_request)
          .and_return(double(collaboration_request_rejected_email: double(deliver_now: true)))
        
        described_class.new.perform(collaboration_request.id, "Rejected")
      end
    end

    context "when recipient has no email" do
      before { author.update!(email: nil) }

      it "does not send email" do
        expect(NotifyMailer).not_to receive(:with)
        
        described_class.new.perform(collaboration_request.id, "Created")
      end
    end

    context "when rate limited" do
      it "does not send email when rate limited" do
        allow_any_instance_of(RateLimitChecker).to receive(:limit_by_email_recipient_address)
          .and_return(true)
        
        expect(NotifyMailer).not_to receive(:with)
        
        described_class.new.perform(collaboration_request.id, "Created")
      end
    end

    it "handles missing collaboration request gracefully" do
      expect(NotifyMailer).not_to receive(:with)
      
      described_class.new.perform(999999, "Created")
    end

    it "is enqueued with correct queue and retry settings" do
      expect(described_class.sidekiq_options["queue"]).to eq("mailers")
      expect(described_class.sidekiq_options["retry"]).to eq(10)
    end
  end

  describe "recipient determination" do
    let(:worker) { described_class.new }

    it "sends to author for Created action" do
      recipient = worker.send(:determine_recipient, collaboration_request, "Created")
      expect(recipient).to eq(author)
    end

    it "sends to requester for Accepted action" do
      recipient = worker.send(:determine_recipient, collaboration_request, "Accepted")
      expect(recipient).to eq(requester)
    end

    it "sends to requester for Rejected action" do
      recipient = worker.send(:determine_recipient, collaboration_request, "Rejected")
      expect(recipient).to eq(requester)
    end
  end
end
