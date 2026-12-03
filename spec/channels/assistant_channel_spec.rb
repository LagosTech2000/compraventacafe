require "rails_helper"

RSpec.describe AssistantChannel, type: :channel do
  it "streams each user only their own answers, while the assistant is theirs" do
    admin = create(:user, :admin)
    stub_connection current_user: admin
    subscribe
    expect(subscription).to be_rejected

    turn_on_assistant
    subscribe
    expect(subscription).to be_confirmed
    expect(subscription).to have_stream_for(admin)

    stub_connection current_user: create(:user)
    subscribe
    expect(subscription).to be_rejected
  end
end
