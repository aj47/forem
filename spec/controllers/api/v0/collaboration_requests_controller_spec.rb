require "rails_helper"

RSpec.describe Api::V0::CollaborationRequestsController, type: :controller do
  let(:requester) { create(:user) }
  let(:author) { create(:user) }
  let(:article) { create(:article, user: author, published: true) }
  let(:collaboration_request) { create(:collaboration_request, requester: requester, article: article) }

  describe "GET #index" do
    context "when user is authenticated" do
      before { sign_in requester }

      it "returns http success" do
        get :index, format: :json
        expect(response).to have_http_status(:success)
      end

      it "returns collaboration requests as JSON" do
        collaboration_request # create the request
        get :index, format: :json
        expect(response.content_type).to include("application/json")
        json_response = JSON.parse(response.body)
        expect(json_response).to be_an(Array)
      end

      it "includes pagination" do
        get :index, params: { page: 1, per_page: 10 }, format: :json
        expect(response).to have_http_status(:success)
      end
    end

    context "when user is not authenticated" do
      it "returns unauthorized" do
        get :index, format: :json
        expect(response).to have_http_status(:unauthorized)
      end
    end
  end

  describe "GET #show" do
    context "when user is authorized" do
      before { sign_in requester }

      it "returns http success" do
        get :show, params: { id: collaboration_request.id }, format: :json
        expect(response).to have_http_status(:success)
      end

      it "returns the collaboration request as JSON" do
        get :show, params: { id: collaboration_request.id }, format: :json
        json_response = JSON.parse(response.body)
        expect(json_response["id"]).to eq(collaboration_request.id)
        expect(json_response["status"]).to eq(collaboration_request.status)
      end
    end

    context "when collaboration request not found" do
      before { sign_in requester }

      it "returns not found" do
        get :show, params: { id: 999999 }, format: :json
        expect(response).to have_http_status(:not_found)
      end
    end
  end

  describe "POST #create" do
    let(:valid_params) do
      {
        article_id: article.id,
        collaboration_request: { message: "I'd love to collaborate!" }
      }
    end

    context "when user is authenticated and authorized" do
      before { sign_in requester }

      it "creates a new collaboration request" do
        expect {
          post :create, params: valid_params, format: :json
        }.to change(CollaborationRequest, :count).by(1)
      end

      it "returns created status" do
        post :create, params: valid_params, format: :json
        expect(response).to have_http_status(:created)
      end

      it "returns the created collaboration request" do
        post :create, params: valid_params, format: :json
        json_response = JSON.parse(response.body)
        expect(json_response["message"]).to eq("I'd love to collaborate!")
        expect(json_response["status"]).to eq("pending")
      end
    end

    context "when rate limited" do
      before do
        sign_in requester
        allow_any_instance_of(RateLimitChecker).to receive(:check_limit!).and_raise(
          RateLimitChecker::LimitReached.new("Rate limit exceeded")
        )
      end

      it "returns too many requests status" do
        post :create, params: valid_params, format: :json
        expect(response).to have_http_status(:too_many_requests)
        json_response = JSON.parse(response.body)
        expect(json_response["error"]).to eq("Rate limit exceeded")
      end
    end

    context "with invalid params" do
      before { sign_in requester }

      it "returns unprocessable entity" do
        invalid_params = valid_params.merge(
          collaboration_request: { message: "a" * 1001 }
        )
        post :create, params: invalid_params, format: :json
        expect(response).to have_http_status(:unprocessable_entity)
      end
    end

    context "when article not found" do
      before { sign_in requester }

      it "returns unprocessable entity" do
        params = valid_params.merge(article_id: 999999)
        post :create, params: params, format: :json
        expect(response).to have_http_status(:unprocessable_entity)
      end
    end
  end

  describe "PATCH #update" do
    context "when article author accepts request" do
      before { sign_in author }

      it "accepts the request" do
        patch :update, params: { 
          id: collaboration_request.id, 
          action_type: 'accept' 
        }, format: :json
        expect(response).to have_http_status(:success)
        expect(collaboration_request.reload.status).to eq("accepted")
      end

      it "returns the updated collaboration request" do
        patch :update, params: { 
          id: collaboration_request.id, 
          action_type: 'accept' 
        }, format: :json
        json_response = JSON.parse(response.body)
        expect(json_response["status"]).to eq("accepted")
      end
    end

    context "when article author rejects request" do
      before { sign_in author }

      it "rejects the request" do
        patch :update, params: { 
          id: collaboration_request.id, 
          action_type: 'reject' 
        }, format: :json
        expect(response).to have_http_status(:success)
        expect(collaboration_request.reload.status).to eq("rejected")
      end
    end

    context "with invalid action type" do
      before { sign_in author }

      it "returns unprocessable entity" do
        patch :update, params: { 
          id: collaboration_request.id, 
          action_type: 'invalid' 
        }, format: :json
        expect(response).to have_http_status(:unprocessable_entity)
      end
    end

    context "when request cannot be responded to" do
      before do
        sign_in author
        collaboration_request.update!(status: "expired")
      end

      it "returns unprocessable entity" do
        patch :update, params: { 
          id: collaboration_request.id, 
          action_type: 'accept' 
        }, format: :json
        expect(response).to have_http_status(:unprocessable_entity)
      end
    end
  end

  describe "DELETE #destroy" do
    context "when requester deletes their own request" do
      before { sign_in requester }

      it "deletes the request" do
        collaboration_request # create the request
        expect {
          delete :destroy, params: { id: collaboration_request.id }, format: :json
        }.to change(CollaborationRequest, :count).by(-1)
      end

      it "returns no content status" do
        delete :destroy, params: { id: collaboration_request.id }, format: :json
        expect(response).to have_http_status(:no_content)
      end
    end

    context "when user is not authorized" do
      let(:other_user) { create(:user) }
      before { sign_in other_user }

      it "raises authorization error" do
        expect {
          delete :destroy, params: { id: collaboration_request.id }, format: :json
        }.to raise_error(Pundit::NotAuthorizedError)
      end
    end
  end
end
