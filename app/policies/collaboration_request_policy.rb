class CollaborationRequestPolicy < ApplicationPolicy
  def index?
    require_user_in_good_standing!
    true
  end

  def create?
    require_user_in_good_standing!
    return false unless record.is_a?(CollaborationRequest)
    return false unless record.article&.published?
    record.requester_id == user.id && record.recipient_id != user.id
  end

  def update?
    require_user_in_good_standing!
    # Only recipient can accept/reject; requester cannot change status (aside from potential future cancel feature)
    record.recipient_id == user.id
  end

  class Scope < Scope
    def resolve
      scope.where("requester_id = ? OR recipient_id = ?", user.id, user.id)
    end
  end
end

