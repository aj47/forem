class CollaborationRequestPolicy < ApplicationPolicy
  def index?
    user_signed_in?
  end

  def show?
    user_signed_in? && (user_is_requester? || user_is_article_author?)
  end

  def create?
    return false unless user_signed_in?
    return false if user_suspended_or_spam?
    return false unless article_published?
    return false if user_is_article_author?

    true
  end

  def update?
    user_signed_in? && user_is_article_author? && record.can_be_responded_to?
  end

  def destroy?
    user_signed_in? && (user_is_requester? || user_is_article_author? || user_any_admin?)
  end

  def accept?
    update?
  end

  def reject?
    update?
  end

  def permitted_attributes
    if user_is_article_author?
      [:status]
    else
      [:message]
    end
  end

  private

  def user_signed_in?
    user.present?
  end

  def user_suspended_or_spam?
    user.spam_or_suspended?
  end

  def user_is_requester?
    record.requester_id == user.id
  end

  def user_is_article_author?
    record.article.user_id == user.id
  end

  def article_published?
    record.article&.published?
  end

  class Scope < Scope
    def resolve
      return scope.none unless user

      # Users can see their own requests and requests for their articles
      scope.joins(:article)
           .where(
             "collaboration_requests.requester_id = ? OR articles.user_id = ?",
             user.id, user.id
           )
    end
  end
end
