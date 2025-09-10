require "rails_helper"

RSpec.describe "CollaborationRequests", type: :request do
  let(:requester) { create(:user) }
  let(:author) { create(:user) }
  let(:article) { create(:article, user: author, published: true) }
  let(:collaboration_request) { create(:collaboration_request, requester: requester, article: article) }

  describe "GET /collaboration_requests" do
    context "when user is signed in" do
      before { sign_in requester }

      it "returns success" do
        get collaboration_requests_path
        expect(response).to have_http_status(:success)
      end

      it "displays collaboration requests" do
        collaboration_request # create the request
        get collaboration_requests_path
        expect(response.body).to include("Collaboration Requests")
      end
    end

    context "when user is not signed in" do
      it "redirects to sign in" do
        get collaboration_requests_path
        expect(response).to redirect_to(new_user_session_path)
      end
    end
  end

  describe "POST /collaboration_requests" do
    let(:valid_params) do
      {
        article_id: article.id,
        collaboration_request: { message: "I'd love to collaborate!" }
      }
    end

    context "when user is signed in" do
      before { sign_in requester }

      it "creates a collaboration request" do
        expect {
          post collaboration_requests_path, params: valid_params
        }.to change(CollaborationRequest, :count).by(1)
      end

      it "redirects to article with success message" do
        post collaboration_requests_path, params: valid_params
        expect(response).to redirect_to(article)
        follow_redirect!
        expect(response.body).to include("Collaboration request sent successfully!")
      end

      it "triggers background jobs" do
        expect {
          post collaboration_requests_path, params: valid_params
        }.to change(CollaborationRequests::SendNotificationWorker.jobs, :size).by(1)
      end
    end

    context "when rate limited" do
      before do
        sign_in requester
        # Create maximum allowed requests
        5.times do |i|
          create(:collaboration_request, 
                 requester: requester, 
                 article: create(:article, user: author, published: true))
        end
      end

      it "prevents additional requests" do
        post collaboration_requests_path, params: valid_params
        expect(response).to redirect_to(article)
        follow_redirect!
        expect(response.body).to include("rate limit")
      end
    end

    context "with invalid article" do
      before { sign_in requester }

      it "handles non-existent article" do
        invalid_params = valid_params.merge(article_id: 999999)
        post collaboration_requests_path, params: invalid_params
        expect(response).to redirect_to(root_path)
      end
    end
  end

  describe "PATCH /collaboration_requests/:id" do
    context "when article author responds" do
      before { sign_in author }

      it "accepts the request" do
        patch collaboration_request_path(collaboration_request), 
              params: { action_type: 'accept' }
        expect(response).to redirect_to(collaboration_requests_path)
        expect(collaboration_request.reload.status).to eq("accepted")
      end

      it "rejects the request" do
        patch collaboration_request_path(collaboration_request), 
              params: { action_type: 'reject' }
        expect(response).to redirect_to(collaboration_requests_path)
        expect(collaboration_request.reload.status).to eq("rejected")
      end

      it "triggers response notification" do
        expect {
          patch collaboration_request_path(collaboration_request), 
                params: { action_type: 'accept' }
        }.to change(CollaborationRequests::SendResponseNotificationWorker.jobs, :size).by(1)
      end
    end

    context "when unauthorized user tries to respond" do
      let(:other_user) { create(:user) }
      before { sign_in other_user }

      it "raises authorization error" do
        expect {
          patch collaboration_request_path(collaboration_request), 
                params: { action_type: 'accept' }
        }.to raise_error(Pundit::NotAuthorizedError)
      end
    end
  end

  describe "DELETE /collaboration_requests/:id" do
    context "when requester deletes their request" do
      before { sign_in requester }

      it "deletes the request" do
        collaboration_request # create the request
        expect {
          delete collaboration_request_path(collaboration_request)
        }.to change(CollaborationRequest, :count).by(-1)
      end

      it "redirects with success message" do
        delete collaboration_request_path(collaboration_request)
        expect(response).to redirect_to(collaboration_requests_path)
        follow_redirect!
        expect(response.body).to include("deleted")
      end
    end

    context "when article author deletes request" do
      before { sign_in author }

      it "deletes the request" do
        collaboration_request # create the request
        expect {
          delete collaboration_request_path(collaboration_request)
        }.to change(CollaborationRequest, :count).by(-1)
      end
    end
  end

  describe "API endpoints" do
    describe "GET /api/v0/collaboration_requests" do
      before { sign_in requester }

      it "returns JSON response" do
        get "/api/v0/collaboration_requests", headers: { "Accept" => "application/vnd.forem.api-v0+json" }
        expect(response).to have_http_status(:success)
        expect(response.content_type).to include("application/json")
      end
    end

    describe "POST /api/v0/collaboration_requests" do
      let(:api_params) do
        {
          article_id: article.id,
          collaboration_request: { message: "API collaboration request" }
        }
      end

      before { sign_in requester }

      it "creates collaboration request via API" do
        expect {
          post "/api/v0/collaboration_requests", 
               params: api_params,
               headers: { "Accept" => "application/vnd.forem.api-v0+json" }
        }.to change(CollaborationRequest, :count).by(1)
      end

      it "returns created status" do
        post "/api/v0/collaboration_requests", 
             params: api_params,
             headers: { "Accept" => "application/vnd.forem.api-v0+json" }
        expect(response).to have_http_status(:created)
      end
    end
  end

  describe "cache invalidation" do
    before { sign_in requester }

    it "invalidates article cache when request is created" do
      expect(article).to receive(:purge)
      post collaboration_requests_path, params: {
        article_id: article.id,
        collaboration_request: { message: "Test message" }
      }
    end
  end

  describe "user activity tracking" do
    before { sign_in requester }

    it "updates user activity when request is created" do
      user_activity = create(:user_activity, user: requester)
      expect {
        post collaboration_requests_path, params: {
          article_id: article.id,
          collaboration_request: { message: "Test message" }
        }
      }.to change { user_activity.reload.updated_at }
    end
  end
end
