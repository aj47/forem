class CollaborationRequestsController < ApplicationController
  before_action :authenticate_user!
  before_action :set_collaboration_request, only: [:show, :update, :destroy]
  before_action :set_article, only: [:create]

  def index
    @collaboration_requests = policy_scope(CollaborationRequest)
                                .includes(:article, :requester)
                                .recent
                                .page(params[:page])
                                .per(20)

    @sent_requests = @collaboration_requests.for_requester(current_user)
    @received_requests = @collaboration_requests.for_author(current_user)
  end

  def show
    authorize @collaboration_request
  end

  def create
    authorize CollaborationRequest

    rate_limiter.check_limit!(:collaboration_request_creation)

    @collaboration_request = CollaborationRequest.new(collaboration_request_params)
    @collaboration_request.requester = current_user
    @collaboration_request.article = @article

    if @collaboration_request.save
      rate_limiter.track_limit_by_action(:collaboration_request_creation)
      redirect_to @article, notice: "Collaboration request sent successfully!"
    else
      redirect_to @article, alert: @collaboration_request.errors.full_messages.join(", ")
    end
  rescue RateLimitChecker::LimitReached => e
    redirect_to @article, alert: e.message
  end

  def update
    authorize @collaboration_request

    if params[:action_type] == 'accept'
      if @collaboration_request.accept!
        redirect_to collaboration_requests_path, notice: "Collaboration request accepted!"
      else
        redirect_to collaboration_requests_path, alert: "Cannot accept this request"
      end
    elsif params[:action_type] == 'reject'
      if @collaboration_request.reject!
        redirect_to collaboration_requests_path, notice: "Collaboration request declined"
      else
        redirect_to collaboration_requests_path, alert: "Cannot reject this request"
      end
    else
      redirect_to collaboration_requests_path, alert: "Invalid action"
    end
  end

  def destroy
    authorize @collaboration_request

    if @collaboration_request.destroy
      redirect_to collaboration_requests_path, notice: "Collaboration request deleted"
    else
      redirect_to collaboration_requests_path, alert: "Cannot delete this request"
    end
  end

  private

  def set_collaboration_request
    @collaboration_request = CollaborationRequest.find(params[:id])
  rescue ActiveRecord::RecordNotFound
    redirect_to collaboration_requests_path, alert: "Collaboration request not found"
  end

  def set_article
    @article = Article.find(params[:article_id])
  rescue ActiveRecord::RecordNotFound
    redirect_to root_path, alert: "Article not found"
  end

  def collaboration_request_params
    params.require(:collaboration_request).permit(:message)
  end

  def rate_limiter
    current_user.rate_limiter
  end
end
