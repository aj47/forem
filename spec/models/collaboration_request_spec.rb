require "rails_helper"

RSpec.describe CollaborationRequest, type: :model do
  let(:requester) { create(:user) }
  let(:author) { create(:user) }
  let(:article) { create(:article, user: author, published: true) }
  let(:collaboration_request) { build(:collaboration_request, requester: requester, article: article) }

  describe "associations" do
    it { is_expected.to belong_to(:requester).class_name("User") }
    it { is_expected.to belong_to(:article) }
    it { is_expected.to belong_to(:subforem).optional }
  end

  describe "validations" do
    subject { build(:collaboration_request, requester: requester, article: article) }

    it { is_expected.to validate_inclusion_of(:status).in_array(CollaborationRequest::STATUSES) }
    it { is_expected.to validate_uniqueness_of(:requester_id).scoped_to(:article_id) }
    it { is_expected.to validate_length_of(:message).is_at_most(1000) }

    context "custom validations" do
      it "prevents requesting collaboration on own article" do
        request = build(:collaboration_request, requester: author, article: article)
        expect(request).not_to be_valid
        expect(request.errors[:requester]).to include("cannot request collaboration on own article")
      end

      it "requires article to be published" do
        unpublished_article = create(:article, user: author, published: false)
        request = build(:collaboration_request, requester: requester, article: unpublished_article)
        expect(request).not_to be_valid
        expect(request.errors[:article]).to include("must be published")
      end

      it "prevents creating expired requests" do
        request = build(:collaboration_request, requester: requester, article: article, expires_at: 1.day.ago)
        expect(request).not_to be_valid
        expect(request.errors[:expires_at]).to include("cannot be in the past")
      end
    end
  end

  describe "scopes" do
    let!(:pending_request) { create(:collaboration_request, requester: requester, article: article, status: "pending") }
    let!(:accepted_request) { create(:collaboration_request, requester: requester, article: create(:article, user: author, published: true), status: "accepted") }
    let!(:rejected_request) { create(:collaboration_request, requester: requester, article: create(:article, user: author, published: true), status: "rejected") }
    let!(:expired_request) { create(:collaboration_request, requester: requester, article: create(:article, user: author, published: true), status: "expired") }

    it "filters by status" do
      expect(CollaborationRequest.pending).to include(pending_request)
      expect(CollaborationRequest.accepted).to include(accepted_request)
      expect(CollaborationRequest.rejected).to include(rejected_request)
      expect(CollaborationRequest.expired).to include(expired_request)
    end

    it "filters active requests" do
      expect(CollaborationRequest.active).to include(pending_request, accepted_request)
      expect(CollaborationRequest.active).not_to include(rejected_request, expired_request)
    end

    it "filters by requester and author" do
      expect(CollaborationRequest.for_requester(requester)).to include(pending_request, accepted_request)
      expect(CollaborationRequest.for_author(author)).to include(pending_request, accepted_request)
    end
  end

  describe "callbacks" do
    it "sets expires_at before validation" do
      request = build(:collaboration_request, requester: requester, article: article, expires_at: nil)
      request.valid?
      expect(request.expires_at).to be_within(1.minute).of(30.days.from_now)
    end

    it "sets subforem from article" do
      subforem = create(:subforem)
      article.update!(subforem: subforem)
      request = build(:collaboration_request, requester: requester, article: article)
      request.valid?
      expect(request.subforem_id).to eq(subforem.id)
    end
  end

  describe "status methods" do
    it "correctly identifies status" do
      request = create(:collaboration_request, requester: requester, article: article, status: "pending")
      expect(request).to be_pending
      expect(request).not_to be_accepted
      expect(request).not_to be_rejected
      expect(request).not_to be_expired
    end

    it "identifies expired requests by time" do
      request = build(:collaboration_request, requester: requester, article: article, expires_at: 1.day.ago)
      request.save(validate: false) # Skip validation to create expired request
      expect(request).to be_expired
    end
  end

  describe "#can_be_responded_to?" do
    it "returns true for pending non-expired requests" do
      request = create(:collaboration_request, requester: requester, article: article, status: "pending")
      expect(request.can_be_responded_to?).to be true
    end

    it "returns false for expired requests" do
      request = build(:collaboration_request, requester: requester, article: article, expires_at: 1.day.ago)
      request.save(validate: false) # Skip validation to create expired request
      expect(request.can_be_responded_to?).to be false
    end

    it "returns false for non-pending requests" do
      request = create(:collaboration_request, requester: requester, article: article, status: "accepted")
      expect(request.can_be_responded_to?).to be false
    end
  end

  describe "#accept!" do
    let(:request) { create(:collaboration_request, requester: requester, article: article, status: "pending") }

    it "updates status to accepted and sets responded_at" do
      expect(request.accept!).to be true
      expect(request.reload.status).to eq("accepted")
      expect(request.responded_at).to be_within(1.second).of(Time.current)
    end

    it "returns false for non-respondable requests" do
      request.update!(status: "rejected")
      expect(request.accept!).to be false
    end
  end

  describe "#reject!" do
    let(:request) { create(:collaboration_request, requester: requester, article: article, status: "pending") }

    it "updates status to rejected and sets responded_at" do
      expect(request.reject!).to be true
      expect(request.reload.status).to eq("rejected")
      expect(request.responded_at).to be_within(1.second).of(Time.current)
    end
  end

  describe "#expire!" do
    let(:request) { create(:collaboration_request, requester: requester, article: article, status: "pending") }

    it "updates status to expired" do
      expect(request.expire!).to be true
      expect(request.reload.status).to eq("expired")
    end

    it "returns false for non-pending requests" do
      request.update!(status: "accepted")
      expect(request.expire!).to be false
    end
  end

  describe ".expire_old_requests!" do
    let!(:old_request) do
      request = build(:collaboration_request, requester: requester, article: article, expires_at: 1.day.ago)
      request.save(validate: false) # Skip validation to create expired request
      request
    end
    let!(:new_request) { create(:collaboration_request, requester: requester, article: create(:article, user: author, published: true)) }

    it "expires old pending requests" do
      CollaborationRequest.expire_old_requests!
      expect(old_request.reload.status).to eq("expired")
      expect(new_request.reload.status).to eq("pending")
    end
  end

  describe "#author" do
    it "returns the article author" do
      expect(collaboration_request.author).to eq(author)
    end
  end

  describe "cache busting" do
    let(:request) { create(:collaboration_request, requester: requester, article: article) }

    it "calls bust_cache on save" do
      expect(request).to receive(:bust_cache)
      request.save!
    end
  end

  describe "user activity updates" do
    let(:request) { build(:collaboration_request, requester: requester, article: article) }

    it "calls update_user_activity on save" do
      expect(request).to receive(:update_user_activity)
      request.save!
    end
  end
end
