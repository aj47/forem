module Api
  module V0
    class CollaborationRequestsController < ApiController
      before_action :authenticate_with_api_key_or_current_user!
      before_action :set_collaboration_request, only: [:show, :update, :destroy]
      before_action :set_article, only: [:create]

      def index
        @collaboration_requests = policy_scope(CollaborationRequest)
                                    .includes(:article, :requester)
                                    .recent
                                    .page(params[:page])
                                    .per(params[:per_page] || 30)
      end

      def show
        authorize @collaboration_request
      end

      def create
        authorize CollaborationRequest

        rate_limit!(:collaboration_request_creation)

        @collaboration_request = CollaborationRequest.new(collaboration_request_params)
        @collaboration_request.requester = @user
        @collaboration_request.article = @article

        if @collaboration_request.save
          rate_limiter.track_limit_by_action(:collaboration_request_creation)
          render :show, status: :created
        else
          error_unprocessable_entity(@collaboration_request.errors.full_messages.join(", "))
        end
      end

      def update
        authorize @collaboration_request

        if params[:action_type] == 'accept'
          if @collaboration_request.accept!
            render :show
          else
            error_unprocessable_entity("Cannot accept this request")
          end
        elsif params[:action_type] == 'reject'
          if @collaboration_request.reject!
            render :show
          else
            error_unprocessable_entity("Cannot reject this request")
          end
        else
          error_unprocessable_entity("Invalid action type")
        end
      end

      def destroy
        authorize @collaboration_request

        if @collaboration_request.destroy
          head :no_content
        else
          error_unprocessable_entity("Cannot delete this request")
        end
      end

      private

      def set_collaboration_request
        @collaboration_request = CollaborationRequest.find(params[:id])
      rescue ActiveRecord::RecordNotFound
        error_not_found
      end

      def set_article
        @article = Article.find(params[:article_id])
      rescue ActiveRecord::RecordNotFound
        error_unprocessable_entity("Article not found")
      end

      def collaboration_request_params
        params.require(:collaboration_request).permit(:message)
      end

      def rate_limit!(action)
        rate_limiter.check_limit!(action)
      rescue RateLimitChecker::LimitReached => e
        render json: { error: e.message, status: 429 }, status: :too_many_requests
      end

      def rate_limiter
        @user.rate_limiter
      end
    end
  end
end
