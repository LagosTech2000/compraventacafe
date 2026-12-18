FactoryBot.define do
  factory :credit_supplier do
    sequence(:name) { |n| "Agrocomercial #{n}" }
  end
end
