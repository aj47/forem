require "rails_helper"

RSpec.describe ArticlePreviewCardsController, type: :controller do
  let(:user) { create(:user) }
  let(:article) { create(:article, user: user, published: true) }

  describe "GET #show" do
    context "with valid article id" do
      it "returns the article" do
        get :show, params: { id: article.id }, format: :json
        expect(response).to have_http_status(:ok)

        json_response = JSON.parse(response.body)
        expect(json_response["id"]).to eq(article.id)
        expect(json_response["title"]).to eq(article.title)
        expect(json_response["author"]["name"]).to eq(user.name)
      end
    end

    context "with invalid article id" do
      it "returns not found" do
        expect do
          get :show, params: { id: 999999 }, format: :json
        end.to raise_error(ActiveRecord::RecordNotFound)
      end
    end

    context "with unpublished article" do
      let(:unpublished_article) { create(:article, user: user, published: false) }

      it "returns not found" do
        expect do
          get :show, params: { id: unpublished_article.id }, format: :json
        end.to raise_error(ActiveRecord::RecordNotFound)
      end
    end
  end
end
