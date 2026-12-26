# A drawn signature as signature_pad_controller.js sends it.
module SignatureHelpers
  def signature_points = [ Array.new(12) { |i| [ 40 + (i * 20), i.even? ? 50 : 140 ] } ].to_json
end

RSpec.configure { it.include SignatureHelpers }
