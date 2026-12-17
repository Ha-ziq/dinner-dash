class CategoryPolicy < ApplicationPolicy
  allow_admin :index?, :new?, :create?, :edit?, :update?, :destroy?

  class Scope < ApplicationPolicy::Scope
    def resolve
      scope.all
    end
  end
end
