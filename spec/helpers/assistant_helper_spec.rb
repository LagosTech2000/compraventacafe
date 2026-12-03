require "rails_helper"

RSpec.describe AssistantHelper, type: :helper do
  it "turns paragraphs, lists and bold into HTML and escapes everything else" do
    html = helper.assistant_format("Toca **«Guardar»** <b>ya</b>.\n\n1. Uno\n2. Dos\n\n- a\n- b")
    expect(html).to eq("<p>Toca <strong>«Guardar»</strong> &lt;b&gt;ya&lt;/b&gt;.</p><ol><li>Uno</li><li>Dos</li></ol><ul><li>a</li><li>b</li></ul>")
  end
end
