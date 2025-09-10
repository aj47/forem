require "rails_helper"

RSpec.describe CollaborationRequestPolicy, type: :policy do
  subject { described_class }

  let(:requester) { create(:user) }
  let(:author) { create(:user) }
  let(:admin) { create(:user, :admin) }
  let(:suspended_user) { create(:user, :suspended) }
  let(:article) { create(:article, user: author, published: true) }
  let(:unpublished_article) { create(:article, user: author, published: false) }
  let(:collaboration_request) { create(:collaboration_request, requester: requester, article: article) }

  permissions :index? do
    it "allows signed in users" do
      expect(subject).to permit(requester, CollaborationRequest)
    end

    it "denies anonymous users" do
      expect(subject).not_to permit(nil, CollaborationRequest)
    end
  end

  permissions :show? do
    it "allows the requester to view their request" do
      expect(subject).to permit(requester, collaboration_request)
    end

    it "allows the article author to view requests for their article" do
      expect(subject).to permit(author, collaboration_request)
    end

    it "denies other users" do
      other_user = create(:user)
      expect(subject).not_to permit(other_user, collaboration_request)
    end

    it "denies anonymous users" do
      expect(subject).not_to permit(nil, collaboration_request)
    end
  end

  permissions :create? do
    let(:new_request) { build(:collaboration_request, requester: requester, article: article) }

    it "allows signed in users for published articles" do
      expect(subject).to permit(requester, new_request)
    end

    it "denies suspended users" do
      expect(subject).not_to permit(suspended_user, new_request)
    end

    it "denies requests for unpublished articles" do
      unpublished_request = build(:collaboration_request, requester: requester, article: unpublished_article)
      expect(subject).not_to permit(requester, unpublished_request)
    end

    it "denies authors requesting collaboration on their own articles" do
      own_request = build(:collaboration_request, requester: author, article: article)
      expect(subject).not_to permit(author, own_request)
    end

    it "denies anonymous users" do
      expect(subject).not_to permit(nil, new_request)
    end
  end

  permissions :update? do
    it "allows article authors to update requests for their articles" do
      expect(subject).to permit(author, collaboration_request)
    end

    it "denies requesters from updating their own requests" do
      expect(subject).not_to permit(requester, collaboration_request)
    end

    it "denies updates to non-respondable requests" do
      collaboration_request.update!(status: "accepted")
      expect(subject).not_to permit(author, collaboration_request)
    end

    it "denies other users" do
      other_user = create(:user)
      expect(subject).not_to permit(other_user, collaboration_request)
    end
  end

  permissions :destroy? do
    it "allows requesters to delete their own requests" do
      expect(subject).to permit(requester, collaboration_request)
    end

    it "allows article authors to delete requests for their articles" do
      expect(subject).to permit(author, collaboration_request)
    end

    it "allows admins to delete any request" do
      expect(subject).to permit(admin, collaboration_request)
    end

    it "denies other users" do
      other_user = create(:user)
      expect(subject).not_to permit(other_user, collaboration_request)
    end
  end

  permissions :accept? do
    it "allows article authors to accept requests" do
      expect(subject).to permit(author, collaboration_request)
    end

    it "denies requesters from accepting their own requests" do
      expect(subject).not_to permit(requester, collaboration_request)
    end
  end

  permissions :reject? do
    it "allows article authors to reject requests" do
      expect(subject).to permit(author, collaboration_request)
    end

    it "denies requesters from rejecting their own requests" do
      expect(subject).not_to permit(requester, collaboration_request)
    end
  end

  describe "permitted_attributes" do
    it "allows message for requesters" do
      policy = described_class.new(requester, collaboration_request)
      expect(policy.permitted_attributes).to eq([:message])
    end

    it "allows status for article authors" do
      policy = described_class.new(author, collaboration_request)
      expect(policy.permitted_attributes).to eq([:status])
    end
  end

  describe "Scope" do
    let!(:requester_request) { create(:collaboration_request, requester: requester, article: article) }
    let!(:author_request) { create(:collaboration_request, requester: create(:user), article: create(:article, user: author, published: true)) }
    let!(:other_request) { create(:collaboration_request, requester: create(:user), article: create(:article, published: true)) }

    it "returns requests where user is requester or article author" do
      scope = described_class::Scope.new(requester, CollaborationRequest).resolve
      expect(scope).to include(requester_request)
      expect(scope).not_to include(author_request, other_request)
    end

    it "returns requests for articles authored by user" do
      scope = described_class::Scope.new(author, CollaborationRequest).resolve
      expect(scope).to include(requester_request, author_request)
      expect(scope).not_to include(other_request)
    end

    it "returns empty scope for anonymous users" do
      scope = described_class::Scope.new(nil, CollaborationRequest).resolve
      expect(scope).to be_empty
    end
  end
end
