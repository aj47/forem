class CollaborationRequestsController < ApplicationController
  before_action :authenticate_user!
  after_action :verify_authorized

  def create
    article = Article.find(params[:article_id])
    recipient_id = article.user_id
    cr = CollaborationRequest.new(
      article: article,
      requester: current_user,
      recipient_id: recipient_id,
      message: params[:message]
    )

    authorize cr
    rate_limit!(:collaboration_request_creation)

    if cr.save
      current_user.rate_limiter.track_limit_by_action(:collaboration_request_creation)
      flash[:settings_notice] = I18n.t("controllers.collaboration_requests.requested")
    else
      flash[:error] = cr.errors_as_sentence
    end
    redirect_to article_path(article.username, article.slug)
  end

  def update
    cr = CollaborationRequest.find(params[:id])
    authorize cr

    case params[:decision]
    when "accept"
      cr.update(status: :accepted)
    when "reject"
      cr.update(status: :rejected)
    end

    redirect_back fallback_location: user_settings_path(:collaborations)
  end
end

