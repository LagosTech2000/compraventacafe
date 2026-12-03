# The Asistente de IA (Fernando, 2026-12-02; docs/2026-12-02/PLAN_ASISTENTE_IA.md
# and app/controllers/CLAUDE.md «Asistente de IA»): a help chat about how to
# use the system, built on the help guides (help_guides in es.yml). It sees
# no business data and changes nothing.
module Assistant
  # A development quoted apart (PaidFeature): off until user 1 turns it on.
  FEATURE_KEY = "ai_assistant".freeze

  # The monthly cap of what the assistant spends, in US dollars, both models
  # together: US$10 at first (Fernando, 2026-12-02); user 1 changes it in
  # the Centro de control (Fernando, 2026-12-03; ControlSetting).
  def self.monthly_cap = ControlSetting.current.assistant_monthly_cap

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

  # User 1's master switch in the Centro de control (Fernando, 2026-12-03):
  # off, nobody has the assistant, user 1 included.
  def self.switched_on? = ControlSetting.current.assistant_on?

  def self.client = Anthropic::Client.new(api_key:, max_retries: 2, timeout: 120)

  # This month in Tegucigalpa.
  def self.month_range = Time.current.all_month

  # What the cap counts: this month, or since user 1 last reset the counter
  # in the Centro de control, whichever is later (Fernando, 2026-12-03:
  # e.g. after connecting a new key).
  def self.reset_at
    reset = ControlSetting.current.assistant_spend_reset_at
    reset if reset && reset > month_range.begin
  end

  def self.spend_range = (reset_at || month_range.begin)..month_range.end

  def self.spent_this_month = AssistantUsage.where(created_at: spend_range).sum(:cost)
  def self.remaining_this_month = [ monthly_cap - spent_this_month, 0 ].max
  def self.cap_reached? = spent_this_month >= monthly_cap

  # What the deploy says it is (Render sets RENDER_GIT_COMMIT).
  def self.app_version = ENV["RENDER_GIT_COMMIT"].to_s.first(7).presence || "local"
end
