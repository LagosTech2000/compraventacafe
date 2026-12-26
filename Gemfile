source "https://rubygems.org"

# Bundle edge Rails instead: gem "rails", github: "rails/rails", branch: "main"
gem "rails", "~> 8.1.4"
# The modern asset pipeline for Rails [https://github.com/rails/propshaft]
gem "propshaft"
# Use postgresql as the database for Active Record
gem "pg", "~> 1.1"
# Use the Puma web server [https://github.com/puma/puma]
gem "puma", ">= 5.0"
# Use JavaScript with ESM import maps [https://github.com/rails/importmap-rails]
gem "importmap-rails"
# Hotwire's SPA-like page accelerator [https://turbo.hotwired.dev]
gem "turbo-rails"
# Hotwire's modest JavaScript framework [https://stimulus.hotwired.dev]
gem "stimulus-rails"
# Use Tailwind CSS [https://github.com/rails/tailwindcss-rails]
gem "tailwindcss-rails"
# Use Redis adapter to run Action Cable in production
# gem "redis", ">= 4.0.1"

# Use Active Model has_secure_password [https://guides.rubyonrails.org/active_model_basics.html#securepassword]
gem "bcrypt", "~> 3.1.7"

# Authorization policies [https://github.com/varvet/pundit]
gem "pundit", "~> 2.5"

# The Asistente de IA calls the Claude API (official SDK).
gem "anthropic", "~> 1.0"

# Sign in with a fingerprint or the device's lock (passkeys, WebAuthn).
gem "webauthn", "~> 3.4"

# Windows does not include zoneinfo files, so bundle the tzinfo-data gem
gem "tzinfo-data", platforms: %i[ windows jruby ]

# Reduces boot times through caching; required in config/boot.rb
gem "bootsnap", require: false

# Writes the data backup (.zip with the database dump and a CSV per table).
gem "rubyzip", "~> 3.0", require: "zip"

# The signed completion contract as a PDF, without a browser (CompletionContractPdf).
gem "prawn", "~> 2.5", require: false
gem "prawn-table", "~> 0.2", require: false

group :development, :test do
  # See https://guides.rubyonrails.org/debugging_rails_applications.html#debugging-with-the-debug-gem
  gem "debug", platforms: %i[ mri windows ], require: "debug/prelude"

  # Audits gems for known security defects (use config/bundler-audit.yml to ignore issues)
  gem "bundler-audit", require: false

  # Static analysis for security vulnerabilities [https://brakemanscanner.org/]
  gem "brakeman", require: false

  # Omakase Ruby styling [https://github.com/rails/rubocop-rails-omakase/]
  gem "rubocop-rails-omakase", require: false

  gem "rspec-rails", "~> 8.0"
  gem "factory_bot_rails"

  # Finds queries repeated per row (N+1) and preloads nobody uses
  # (Fernando, 2026-10-18: the app always fast). Warns in development; fails
  # request specs in test (spec/support/bullet.rb).
  gem "bullet"
end

group :test do
  gem "pundit-matchers", "~> 4.0"
  # System specs: the screens run in a headless Chrome, JavaScript included.
  gem "capybara", "~> 3.40"
  # Held at 0.18 (2026-12-01): with 0.21, typing in number fields, scroll
  # loading and a few screens behave differently in 3 system specs.
  gem "cuprite", "~> 0.18.0"
end

group :development do
  # Use console on exceptions pages [https://github.com/rails/web-console]
  gem "web-console"
end

# Report exports (no longer a default gem since Ruby 3.4).
gem "csv", "~> 3.3"

# Throttles requests per IP and bans address scanners (config/initializers/rack_attack.rb).
gem "rack-attack", "~> 6.8"
