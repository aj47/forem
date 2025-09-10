json.id @collaboration_request.id
json.status @collaboration_request.status
json.message @collaboration_request.message
json.expires_at @collaboration_request.expires_at
json.responded_at @collaboration_request.responded_at
json.created_at @collaboration_request.created_at
json.updated_at @collaboration_request.updated_at

json.requester do
  json.id @collaboration_request.requester.id
  json.username @collaboration_request.requester.username
  json.name @collaboration_request.requester.name
  json.profile_image_90 @collaboration_request.requester.profile_image_90
end

json.article do
  json.id @collaboration_request.article.id
  json.title @collaboration_request.article.title
  json.slug @collaboration_request.article.slug
  json.path @collaboration_request.article.path
  json.url @collaboration_request.article.url
  json.published_at @collaboration_request.article.published_at
  json.user do
    json.id @collaboration_request.article.user.id
    json.username @collaboration_request.article.user.username
    json.name @collaboration_request.article.user.name
  end
end
