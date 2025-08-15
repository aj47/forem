json.extract!(
  @article,
  :id, :title, :description, :path, :reading_time, :published_at
)

json.cover_image cloud_cover_url(@article.main_image)
json.tag_list @article.cached_tag_list_array
json.readable_publish_date @article.readable_publish_date

# Article preview content - truncated processed_html for preview
if @article.processed_html.present?
  # Get first paragraph or first 200 characters of content
  preview_content = ActionView::Base.full_sanitizer.sanitize(@article.processed_html)
  json.preview_content preview_content.truncate(200, separator: " ")
else
  json.preview_content @article.description
end

# Author information
json.user do
  json.extract!(@article.user, :id, :name, :username)
  json.profile_image_90 @article.user.profile_image_90
end

# Organization information if present
if @article.organization
  json.organization do
    json.extract!(@article.organization, :id, :name, :slug)
    json.profile_image_90 @article.organization.profile_image_90
  end
end
