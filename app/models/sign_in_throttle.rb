# Failed sign-ins per email address (plan de gobernanza 8.4; Fernando,
# 2026-11-30): after MAX_FAILURES in a row the address is locked for
# BASE_LOCK, and each new lock doubles it (15, 30, 60 min…). A success
# clears it.
#
# It counts addresses, not users: an address nobody uses locks the same way,
# so the answer never tells which accounts exist. It lives in the cache
# (one process, see Presence): a restart forgets it, the per-IP limit of
# SessionsController stays.
class SignInThrottle
  MAX_FAILURES = 5
  BASE_LOCK = 15.minutes
  MAX_LOCK = 24.hours
  # Failures older than this are forgotten.
  WINDOW = 24.hours

  def initialize(email_address)
    @key = "sign_in_throttle:#{Digest::SHA256.hexdigest(email_address.to_s.strip.downcase)}"
  end

  def locked_until
    until_time = state[:locked_until]
    until_time if until_time && until_time > Time.current
  end

  def locked?
    locked_until.present?
  end

  # Minutes left, rounded up, for the message.
  def minutes_left
    ((locked_until - Time.current) / 60.0).ceil
  end

  # Counts one failure. True when this one locks the address.
  def fail!
    data = state
    data[:failures] = data[:failures].to_i + 1
    locked = data[:failures] >= MAX_FAILURES
    if locked
      data[:locks] = data[:locks].to_i + 1
      data[:failures] = 0
      data[:locked_until] = Time.current + [ BASE_LOCK * (2**(data[:locks] - 1)), MAX_LOCK ].min
    end
    Rails.cache.write(@key, data, expires_in: WINDOW + MAX_LOCK)
    locked
  end

  def reset!
    Rails.cache.delete(@key)
  end

  private
    def state
      Rails.cache.read(@key) || {}
    end
end
