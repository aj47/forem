module Admin
  class CollaborationRequestsController < Admin::ApplicationController
    layout "admin"

    def index
      @collaboration_requests = CollaborationRequest.includes(:requester, :article, :subforem)
                                                   .order(created_at: :desc)

      # Apply filters
      @collaboration_requests = @collaboration_requests.where(status: params[:status]) if params[:status].present?
      @collaboration_requests = @collaboration_requests.joins(:requester).where(users: { username: params[:requester] }) if params[:requester].present?
      @collaboration_requests = @collaboration_requests.joins(:article).where(articles: { title: params[:article_title] }) if params[:article_title].present?

      # Search functionality
      if params[:search].present?
        search_term = "%#{params[:search]}%"
        @collaboration_requests = @collaboration_requests.joins(:requester, :article)
                                                         .where(
                                                           "users.username ILIKE ? OR users.name ILIKE ? OR articles.title ILIKE ? OR collaboration_requests.message ILIKE ?",
                                                           search_term, search_term, search_term, search_term
                                                         )
      end

      @collaboration_requests = @collaboration_requests.page(params[:page]).per(25)

      # Stats for dashboard
      @stats = {
        total: CollaborationRequest.count,
        pending: CollaborationRequest.pending.count,
        accepted: CollaborationRequest.accepted.count,
        rejected: CollaborationRequest.rejected.count,
        expired: CollaborationRequest.expired.count
      }
    end

    def show
      @collaboration_request = CollaborationRequest.find(params[:id])
    end

    def update
      @collaboration_request = CollaborationRequest.find(params[:id])

      if @collaboration_request.update(collaboration_request_params)
        redirect_to admin_collaboration_request_path(@collaboration_request),
                    notice: "Collaboration request updated successfully"
      else
        render :show, alert: "Failed to update collaboration request"
      end
    end

    def destroy
      @collaboration_request = CollaborationRequest.find(params[:id])

      if @collaboration_request.destroy
        redirect_to admin_collaboration_requests_path,
                    notice: "Collaboration request deleted successfully"
      else
        redirect_to admin_collaboration_requests_path,
                    alert: "Failed to delete collaboration request"
      end
    end

    private

    def collaboration_request_params
      params.require(:collaboration_request).permit(:status, :message)
    end
  end
end
