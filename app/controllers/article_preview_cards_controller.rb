class ArticlePreviewCardsController < ApplicationController
  layout false

  def show
    @article = Article.published
                     .includes(:user, :organization, :tags)
                     .select(:id, :title, :description, :path, :reading_time, :published_at, 
                            :cached_tag_list, :main_image, :user_id, :organization_id, :processed_html)
                     .find(params[:id])
  end
end
