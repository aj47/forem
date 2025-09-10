module Admin
  class CollaborationRequestsController < Admin::ApplicationController
    layout "admin"

    def index
      @q = params[:q].to_s.strip
      base = ::CollaborationRequest.includes(:article, :requester, :recipient).order(created_at: :desc)
      if @q.present?
        @collaboration_requests = base.where("collaboration_requests.id::text ILIKE ? OR collaboration_requests.message ILIKE ?", "%#{@q}%", "%#{@q}%")
      else
        @collaboration_requests = base
      end
      @collaboration_requests = @collaboration_requests.page(params[:page] || 1).per(50)
    end

    def show
      @collaboration_request = ::CollaborationRequest.find(params[:id])
    end

    private

    def authorize_admin
      authorize ::CollaborationRequest, :access?, policy_class: InternalPolicy
    end
  end
end

