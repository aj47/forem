json.array! @collaboration_requests do |request|
  json.id request.id
  json.status request.status
  json.message request.message
  json.expires_at request.expires_at
  json.responded_at request.responded_at
  json.created_at request.created_at
  json.updated_at request.updated_at

  json.requester do
    json.id request.requester.id
    json.username request.requester.username
    json.name request.requester.name
    json.profile_image_90 request.requester.profile_image_90
  end

  json.article do
    json.id request.article.id
    json.title request.article.title
    json.slug request.article.slug
    json.path request.article.path
    json.url request.article.url
    json.published_at request.article.published_at
    json.user do
      json.id request.article.user.id
      json.username request.article.user.username
      json.name request.article.user.name
    end
  end
end
