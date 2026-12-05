FactoryBot.define do
  factory :farm do
    sequence(:name) { |n| "Finca #{n}" }
  end

  factory :expense_category do
    sequence(:name) { |n| "Categoría #{n}" }
  end

  factory :payroll do
    farm
    created_by { SpecOwner.user || association(:user) }
    sequence(:name) { |n| "Planilla #{n}" }
    kind { "daily" }
    pay_frequency { "weekly" }
    starts_on { Date.new(2026, 9, 1) }
    can_price { kind == "harvest" ? 25 : nil }
  end

  factory :payroll_role do
    payroll
    sequence(:name) { |n| "Rol #{n}" }
    daily_wage { 300 }
  end

  factory :payroll_member do
    payroll
    person { create(:person, :collaborator) }
    role { payroll.daily? ? create(:payroll_role, payroll:) : nil }
  end

  factory :payroll_advance do
    member { association(:payroll_member) }
    payroll { member.payroll }
    money_account
    created_by { SpecOwner.user || association(:user) }
    given_on { payroll.starts_on }
    amount { 500 }
    payment_method { "cash" }
  end

  factory :payroll_expense do
    payroll
    association :category, factory: :expense_category
    created_by { SpecOwner.user || association(:user) }
    spent_on { payroll.starts_on }
    description { "Transporte de personal" }
    amount { 500 }
  end
end
