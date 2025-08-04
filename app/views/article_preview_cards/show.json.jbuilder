json.extract!(
  @article,
  :id, :title, :description, :readable_publish_date, :reading_time,
  :comments_count, :public_reactions_count, :path
)

json.author do
  json.extract!(
    @article.user,
    :id, :name, :username
  )
  json.profile_image @article.user.profile_image_url_for(length: 90)
end

if @article.organization
  json.organization do
    json.extract!(
      @article.organization,
      :id, :name, :slug
    )
    json.profile_image @article.organization.profile_image_url_for(length: 90)
  end
end

json.cover_image cloud_cover_url(@article.main_image) if @article.main_image
json.published_at utc_iso_timestamp(@article.published_at)
json.tags @article.cached_tag_list_array
json.url URL.article(@article)
