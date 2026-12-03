module Assistant
  # The server's check of every answer before it is shown (Fernando,
  # 2026-12-02: «no código»): an answer that carries code of any kind is
  # replaced with «No estoy diseñado para eso». The rules already forbid it;
  # this catches what slips through.
  module CodeGuard
    PATTERNS = [
      /```|~~~/,                                             # code fences
      /<\/?[a-z][a-z0-9-]*(\s[^>]*)?>/i,                     # HTML or XML tags
      /\b(select|insert|update|delete)\b[^.\n]{0,80}\b(from|into|set|where)\b\s+[a-z_"`]/i, # SQL
      /\b(create|alter|drop)\s+(table|index|database)\b/i,
      /^\s*(def|class|module|function|const|let|var|import|require|SELECT)\s+[A-Za-z_]/,
      /\b(def|function)\s+[a-z_]\w*\s*\(/,                   # function definitions
      /\b\w+\.(find|where|update!?|destroy|create!?)\(/,     # Ruby / Rails calls
      /\bbin\/rails\b|\brails (console|runner|db:)/i,
      /\$\(|`[^`\n]*;[^`\n]*`/,                             # shell
      /=>\s*[:"'\w]|->\s*\{|\}\s*\)/                           # code punctuation
    ].freeze

    def self.code?(text) = PATTERNS.any? { text.match?(it) }
  end
end
