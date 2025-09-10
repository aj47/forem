require "rails_helper"

RSpec.describe CollaborationRequestsController, type: :controller do
  let(:requester) { create(:user) }
  let(:author) { create(:user) }
  let(:article) { create(:article, user: author, published: true) }
  let(:collaboration_request) { create(:collaboration_request, requester: requester, article: article) }

  describe "GET #index" do
    context "when user is signed in" do
      before { sign_in requester }

      it "returns http success" do
        get :index
        expect(response).to have_http_status(:success)
      end

      it "assigns collaboration requests" do
        get :index
        expect(assigns(:collaboration_requests)).to be_present
        expect(assigns(:sent_requests)).to be_present
        expect(assigns(:received_requests)).to be_present
      end
    end

    context "when user is not signed in" do
      it "redirects to sign in" do
        get :index
        expect(response).to redirect_to(new_user_session_path)
      end
    end
  end

  describe "GET #show" do
    context "when user is authorized" do
      before { sign_in requester }

      it "returns http success" do
        get :show, params: { id: collaboration_request.id }
        expect(response).to have_http_status(:success)
      end

      it "assigns the collaboration request" do
        get :show, params: { id: collaboration_request.id }
        expect(assigns(:collaboration_request)).to eq(collaboration_request)
      end
    end

    context "when user is not authorized" do
      let(:other_user) { create(:user) }
      before { sign_in other_user }

      it "raises authorization error" do
        expect {
          get :show, params: { id: collaboration_request.id }
        }.to raise_error(Pundit::NotAuthorizedError)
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

    context "when user is signed in and authorized" do
      before { sign_in requester }

      it "creates a new collaboration request" do
        expect {
          post :create, params: valid_params
        }.to change(CollaborationRequest, :count).by(1)
      end

      it "redirects to article with success notice" do
        post :create, params: valid_params
        expect(response).to redirect_to(article)
        expect(flash[:notice]).to eq("Collaboration request sent successfully!")
      end

      it "assigns correct attributes" do
        post :create, params: valid_params
        request = CollaborationRequest.last
        expect(request.requester).to eq(requester)
        expect(request.article).to eq(article)
        expect(request.message).to eq("I'd love to collaborate!")
      end
    end

    context "when rate limited" do
      before do
        sign_in requester
        allow_any_instance_of(RateLimitChecker).to receive(:check_limit!).and_raise(
          RateLimitChecker::LimitReached.new("Rate limit exceeded")
        )
      end

      it "redirects with error message" do
        post :create, params: valid_params
        expect(response).to redirect_to(article)
        expect(flash[:alert]).to eq("Rate limit exceeded")
      end
    end

    context "with invalid params" do
      before { sign_in requester }

      it "redirects with error message" do
        invalid_params = valid_params.merge(
          collaboration_request: { message: "a" * 1001 }
        )
        post :create, params: invalid_params
        expect(response).to redirect_to(article)
        expect(flash[:alert]).to be_present
      end
    end
  end

  describe "PATCH #update" do
    context "when article author accepts request" do
      before { sign_in author }

      it "accepts the request" do
        patch :update, params: { id: collaboration_request.id, action_type: 'accept' }
        expect(collaboration_request.reload.status).to eq("accepted")
        expect(response).to redirect_to(collaboration_requests_path)
        expect(flash[:notice]).to eq("Collaboration request accepted!")
      end
    end

    context "when article author rejects request" do
      before { sign_in author }

      it "rejects the request" do
        patch :update, params: { id: collaboration_request.id, action_type: 'reject' }
        expect(collaboration_request.reload.status).to eq("rejected")
        expect(response).to redirect_to(collaboration_requests_path)
        expect(flash[:notice]).to eq("Collaboration request declined")
      end
    end

    context "with invalid action type" do
      before { sign_in author }

      it "redirects with error" do
        patch :update, params: { id: collaboration_request.id, action_type: 'invalid' }
        expect(response).to redirect_to(collaboration_requests_path)
        expect(flash[:alert]).to eq("Invalid action")
      end
    end

    context "when user is not authorized" do
      before { sign_in requester }

      it "raises authorization error" do
        expect {
          patch :update, params: { id: collaboration_request.id, action_type: 'accept' }
        }.to raise_error(Pundit::NotAuthorizedError)
      end
    end
  end

  describe "DELETE #destroy" do
    context "when requester deletes their own request" do
      before { sign_in requester }

      it "deletes the request" do
        collaboration_request # create the request
        expect {
          delete :destroy, params: { id: collaboration_request.id }
        }.to change(CollaborationRequest, :count).by(-1)
      end

      it "redirects with success notice" do
        delete :destroy, params: { id: collaboration_request.id }
        expect(response).to redirect_to(collaboration_requests_path)
        expect(flash[:notice]).to eq("Collaboration request deleted")
      end
    end

    context "when user is not authorized" do
      let(:other_user) { create(:user) }
      before { sign_in other_user }

      it "raises authorization error" do
        expect {
          delete :destroy, params: { id: collaboration_request.id }
        }.to raise_error(Pundit::NotAuthorizedError)
      end
    end
  end

  describe "error handling" do
    before { sign_in requester }

    it "handles record not found" do
      get :show, params: { id: 999999 }
      expect(response).to redirect_to(collaboration_requests_path)
      expect(flash[:alert]).to eq("Collaboration request not found")
    end
  end
end
