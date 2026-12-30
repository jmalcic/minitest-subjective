# frozen_string_literal: true

require 'test_helper'

module Minitest
  module Subjective
    class RailsTest < Minitest::Test
      APP_FILES = {
        'bin/rails' => <<~RUBY,
          APP_PATH = File.expand_path('../config/application', __dir__)
          require 'bundler/setup'
          require 'rails/commands'
        RUBY
        'Rakefile' => <<~RUBY,
          require_relative 'config/application'
          Rails.application.load_tasks
        RUBY
        'config/application.rb' => <<~RUBY,
          require 'rails'
          require 'action_controller/railtie'
          require 'rails/test_unit/railtie'
          Bundler.require

          class TestApp < Rails::Application
            config.load_defaults Rails::VERSION::STRING.to_f
            config.eager_load = false
            config.logger = Logger.new(nil)
          end
        RUBY
        'config/environment.rb' => <<~RUBY,
          require_relative 'application'
          Rails.application.initialize!
        RUBY
        'app/models/widget.rb' => <<~RUBY,
          class Widget
            def used = :used
            def unused = :unused
          end
        RUBY
        'test/widget_test.rb' => <<~RUBY
          require_relative '../config/environment'
          require 'rails/test_help'

          class WidgetTest < ActiveSupport::TestCase
            # Loads Widget while test files are still being loaded.
            class TestWidget < Widget; end

            test 'is used' do
              assert_equal :used, TestWidget.new.used
            end
          end
        RUBY
      }.freeze

      test 'measures files loaded by test files when using the flag' do
        assert_measured '--subjective'
      end

      test 'measures files loaded by test files when using the env var' do
        assert_measured env: '1'
      end

      test 'measures files loaded by test files when using the env var with a path' do
        assert_measured 'test/widget_test.rb', env: '1'
      end

      test 'does not report coverage unless enabled' do
        refute_measured
      end

      private

      def refute_measured(...)
        run_app_tests(...).then do |stdout, stderr|
          assert_empty stderr
          assert_match '1 runs, 1 assertions, 0 failures, 0 errors', stdout
          refute_match 'Coverage for', stdout
        end
      end

      def assert_measured(...)
        run_app_tests(...).then do |stdout, stderr|
          assert_empty stderr
          assert_match '1 runs, 1 assertions, 0 failures, 0 errors', stdout
          assert_match Regexp.new('Coverage for Widget:\n.*Coverage missing!'), stdout
        end
      end

      def run_app_tests(*, env: nil)
        with_app do |dir|
          capture_subprocess_io do
            system({ 'RUBYOPT' => nil, 'RAILS_ENV' => nil, 'MINITEST_SUBJECTIVE' => env, 'BUNDLE_GEMFILE' => gemfile },
                   RbConfig.ruby, 'bin/rails', 'test', *, chdir: dir)
          end
        end
      end

      def gemfile = File.expand_path('../../Gemfile', __dir__)

      def with_app
        Dir.mktmpdir do |dir|
          APP_FILES.each do |path, content|
            Pathname(dir).join(path)
                         .tap { it.dirname.mkpath }
                         .write(content)
          end
          yield dir
        end
      end
    end
  end
end
