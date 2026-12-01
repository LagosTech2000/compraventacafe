class Session < ApplicationRecord
  # last_seen_at moves at most once per this long: a request does not write
  # on every page.
  SEEN_EVERY = 1.minute
  PATH_LENGTH = 300
  TITLE_LENGTH = 150

  # A session ends after IDLE_TIMEOUT without a request and, used or not,
  # MAX_AGE after it started (plan de gobernanza 2.4 y 8.5; Fernando,
  # 2026-11-30: «2 horas sin uso y 7 días como máximo»).
  IDLE_TIMEOUT = 2.hours
  MAX_AGE = 7.days

  belongs_to :user

  # A session never seen counts from when it started.
  scope :unexpired, -> { where(created_at: MAX_AGE.ago..).where("COALESCE(sessions.last_seen_at, sessions.created_at) >= ?", IDLE_TIMEOUT.ago) }

  def expired?
    created_at < MAX_AGE.ago || (last_seen_at || created_at) < IDLE_TIMEOUT.ago
  end

  # This session did something now (a page, a tab closing): Presence's
  # "recent activity". Skips callbacks and updated_at: it is not a change.
  def seen!(force: false)
    return unless force || last_seen_at.nil? || last_seen_at < SEEN_EVERY.ago

    update_column(:last_seen_at, Time.current)
  end

  # The page this session just opened (presence.js): its path and title, for
  # the user with id 1 (Presence::WATCHER_IDS), who also sees the user's
  # recent pages (PageVisit). Also counts as activity.
  def visited!(path:, title:)
    path = path.to_s.first(PATH_LENGTH)
    # Only this app's own paths: never "//host" or "/\host", which a
    # browser opens as another site (the watcher's card links to it).
    path = nil unless path.match?(%r{\A/(?![/\\])})
    title = title.to_s.squish.first(TITLE_LENGTH).presence
    now = Time.current
    transaction do
      update_columns(last_path: path, last_page_title: title, last_seen_at: now)
      PageVisit.record!(user:, path:, title:, at: now) if path
    end
  end
end
