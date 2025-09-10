module Api
  module V1
    class CollaborationRequestsController < ApiController
      before_action :authenticate_with_api_key_or_current_user!

      def index
        requests = policy_scope(::CollaborationRequest).order(created_at: :desc)
        if params[:direction] == "incoming"
          requests = requests.where(recipient_id: @user.id)
        elsif params[:direction] == "outgoing"
          requests = requests.where(requester_id: @user.id)
        end

        render json: requests.as_json(only: %i[id status message created_at updated_at], include: {
          article: { only: %i[id title slug user_id], methods: %i[path url] },
          requester: { only: %i[id name username] },
          recipient: { only: %i[id name username] }
        })
      end

      def create
        article = Article.find(params.require(:article_id))
        cr = ::CollaborationRequest.new(
          article: article,
          requester: @user,
          recipient_id: article.user_id,
          message: params[:message]
        )
        authorize cr, :create?

        rate_limiter = @user.rate_limiter
        rate_limiter.check_limit!(:collaboration_request_creation)

        if cr.save!
          rate_limiter.track_limit_by_action(:collaboration_request_creation)
          render json: cr.as_json(only: %i[id status message]), status: :created
        end
      end

      def update
        cr = ::CollaborationRequest.find(params[:id])
        authorize cr, :update?

        case params[:decision]
        when "accept"
          cr.update!(status: :accepted)
        when "reject"
          cr.update!(status: :rejected)
        end

        render json: cr.as_json(only: %i[id status message])
      end
    end
  end
end

