require "rails_helper"

RSpec.describe PasswordPolicy do
  def problems(password, **personal) = described_class.problems(password, **personal)

  it "accepts 12 or more characters with uppercase, lowercase, number and symbol" do
    expect(problems("Bodega-Norte-42!")).to be_empty
    expect(problems("Ñandú y café 9")).to be_empty # accents and a space count
  end

  it "names each rule a password breaks" do
    expect(problems("xyz")).to contain_exactly(:too_short, :no_uppercase, :no_digit, :no_symbol)
    expect(problems("ABCDEFGHIJK1!")).to eq([ :no_lowercase ])
  end

  it "refuses the user's name or the start of their email, without accents or case" do
    expect(problems("Mejía-Bodega-42!", name: "Beto Mejia")).to include(:has_personal_data)
    expect(problems("Fernando#2026xx", email: "fernando.l@example.com")).to include(:has_personal_data)
    expect(problems("Ana-Bodega-4242!", name: "Ana Paz")).not_to include(:has_personal_data) # too short to count
  end

  it "refuses common passwords dressed up with digits and symbols" do
    expect(problems("Contraseña2026!")).to include(:common)
    expect(problems("Password-1234")).to include(:common)
    expect(problems("Bodega-Norte-42!")).not_to include(:common)
  end
end

RSpec.describe User, "password" do
  it "cannot keep the password it already has" do
    user = create(:user)
    user.password = AuthenticationHelpers::PASSWORD
    expect(user).not_to be_valid
    expect(user.errors.of_kind?(:password, :password_same_as_before)).to be(true)
  end

  it "says the length only once" do
    user = build(:user, password: "Ab1!")
    user.valid?
    expect(user.errors.where(:password).map(&:type)).to eq([ :password_format ])
  end
end
