# A signature drawn with a finger (signature_pad_controller.js): strokes of
# [x, y] points in a WIDTH × HEIGHT box. Kept as points, not as a picture,
# so nothing the browser sends is ever opened as a file, and it draws sharp
# on screen (SVG) and on paper (PDF).
class DrawnSignature
  WIDTH = 600
  HEIGHT = 200
  MAX_STROKES = 200
  MAX_POINTS = 6_000
  # Less than this is a slip of the finger, not a signature.
  MIN_POINTS = 8
  MIN_EXTENT = 40

  # The strokes in what the form sent, or nil when it is not a signature.
  def self.parse(json)
    strokes = JSON.parse(json.to_s)
    new(strokes).valid? ? strokes : nil
  rescue JSON::ParserError
    nil
  end

  attr_reader :strokes

  def initialize(strokes)
    @strokes = strokes
  end

  def valid?
    return false unless strokes.is_a?(Array) && strokes.size.between?(1, MAX_STROKES)
    return false unless strokes.all? { |stroke| stroke.is_a?(Array) && stroke.any? && stroke.all? { point?(it) } }

    points = strokes.flatten(1)
    points.size.between?(MIN_POINTS, MAX_POINTS) && [ extent(points, 0), extent(points, 1) ].max >= MIN_EXTENT
  end

  private
    def point?(point)
      point.is_a?(Array) && point.size == 2 && point.all?(Integer) && point[0].between?(0, WIDTH) && point[1].between?(0, HEIGHT)
    end

    def extent(points, axis) = points.map { it[axis] }.minmax.reduce(:-).abs
end
