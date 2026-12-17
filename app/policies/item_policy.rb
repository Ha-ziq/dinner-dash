class ItemPolicy < ApplicationPolicy
  allow_admin :index?, :new?, :create?, :edit?, :update?, :retire?, :restore?

  class Scope < ApplicationPolicy::Scope
    def resolve
      scope.all
    end
  end
end
