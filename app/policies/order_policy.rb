class OrderPolicy < ApplicationPolicy
  def index?
    user.present?
  end

  def show?
    admin? || owner?
  end

  def cancel?
    return record.can_transition_to?(:cancelled) if admin?

    owner? && record.ordered?
  end

  private

  def admin?
    user&.admin? || false
  end

  def owner?
    user.present? && record.user_id == user.id
  end

  class Scope < ApplicationPolicy::Scope
    def resolve
      return scope.none unless user
      return scope.all if user.admin?

      scope.where(user:)
    end
  end
end
