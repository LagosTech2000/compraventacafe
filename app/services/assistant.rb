# The Asistente de IA (Fernando, 2026-12-02; docs/2026-12-02/PLAN_ASISTENTE_IA.md
# and app/controllers/CLAUDE.md «Asistente de IA»): a help chat about how to
# use the system, built on the help guides (help_guides in es.yml). It sees
# no business data and changes nothing.
module Assistant
  # A development quoted apart (PaidFeature): off until user 1 turns it on.
  FEATURE_KEY = "ai_assistant".freeze

  # The monthly cap of what the assistant spends, in US dollars (Fernando,
  # 2026-12-02). Both models spend from it.
  MONTHLY_CAP = BigDecimal("10")

  # The models offered: Haiku by default, Sonnet on request with a cost
  # warning (Fernando, 2026-12-02). Prices per million tokens, US dollars,
  # from the Claude API price list: input, output, cache read and 5-minute
  # cache write (1.25 × input).
  Model = Data.define(:key, :id, :input, :output, :cache_read, :cache_write)

  MODELS = {
    "haiku" => Model.new(key: "haiku", id: "claude-haiku-5-5",
                         input: BigDecimal("0.10"), output: BigDecimal("0.50"),
                         cache_read: BigDecimal("0.01"), cache_write: BigDecimal("0.125")),
    "sonnet" => Model.new(key: "sonnet", id: "claude-sonnet-5-5",
                          input: BigDecimal("2"), output: BigDecimal("10"),
                          cache_read: BigDecimal("0.10"), cache_write: BigDecimal("2.5"))
  }.freeze

  DEFAULT_MODEL = "haiku".freeze

  def self.model(key) = MODELS.fetch(key.to_s, MODELS.fetch(DEFAULT_MODEL))

  # The API key lives only in Render's environment (Fernando, 2026-12-02).
  def self.api_key = ENV["ANTHROPIC_API_KEY"].presence
  def self.configured? = api_key.present?

  # «Configurada (…abcd)»: never more than the last four characters.
  def self.key_hint = api_key && "…#{api_key.last(4)}"

  def self.enabled? = PaidFeature.enabled?(FEATURE_KEY)

  def self.client = Anthropic::Client.new(api_key:, max_retries: 2, timeout: 120)

  # This month in Tegucigalpa.
  def self.month_range = Time.current.all_month

  def self.spent_this_month = AssistantUsage.where(created_at: month_range).sum(:cost)
  def self.remaining_this_month = [ MONTHLY_CAP - spent_this_month, 0 ].max
  def self.cap_reached? = spent_this_month >= MONTHLY_CAP

  # What the deploy says it is (Render sets RENDER_GIT_COMMIT).
  def self.app_version = ENV["RENDER_GIT_COMMIT"].to_s.first(7).presence || "local"
end
