FactoryBot.define do
  factory :completion_contract do
    signer { association(:user, :admin) }
    title { "Contrato de prueba" }
    body { "<p>Texto de prueba</p>" }
    amount { 100 }
  end
end
