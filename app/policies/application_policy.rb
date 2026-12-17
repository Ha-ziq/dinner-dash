class ApplicationPolicy
  attr_reader :user, :record

  # Declares actions only admins may perform, e.g. allow_admin :create?, :update?
  # Each name becomes a method that returns admin?.
  def self.allow_admin(*actions)
    actions.each { |action| define_method(action) { admin? } }
  end

  def initialize(user, record)
    @user = user
    @record = record
  end

  def index?
    false
  end

  def show?
    false
  end

  def create?
    false
  end

  def new?
    false
  end

  def update?
    false
  end

  def edit?
    false
  end

  def destroy?
    false
  end

  private

  def admin?
    user&.admin? || false
  end

  class Scope
    attr_reader :user, :scope

    def initialize(user, scope)
      @user = user
      @scope = scope
    end

    def resolve
      raise NotImplementedError, "Define a policy scope for this model"
    end
  end
end
