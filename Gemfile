# frozen_string_literal: true

source 'https://rubygems.org'

# Specify your gem's dependencies in minitest-subjective.gemspec
gemspec

gem 'irb'
gem 'rake', '~> 13.0'

# Test against other Rails and Minitest versions with a separate lockfile, e.g.
#   BUNDLE_LOCKFILE=Gemfile.rails.lock RAILS_VERSION='~> 7.1.0' MINITEST_VERSION='~> 5.0' bundle exec rake test
gem 'minitest', ENV.fetch('MINITEST_VERSION', '>= 0')
gem 'minitest-mock'
gem 'railties', ENV.fetch('RAILS_VERSION', '>= 7.0')

gem 'rubocop', '~> 1.93'

gem 'rubocop-minitest', '~> 0.42.0', require: false
gem 'rubocop-performance', '~> 1.27', require: false
gem 'rubocop-rake', '~> 0.7.1', require: false

gem 'zeitwerk', '~> 2.8'
