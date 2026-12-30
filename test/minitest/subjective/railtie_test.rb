# frozen_string_literal: true

require 'test_helper'
require 'open3'
require 'active_support/core_ext/module/delegation'
require 'rails/railtie'
require 'minitest/subjective/railtie'

module Minitest
  module Subjective
    class RailtieTest < Minitest::Test
      setup do
        @initializer = Railtie.initializers.find { |i| i.name == 'minitest_subjective.start_coverage' }
        @coverage_mock = Minitest::Mock.new(Coverage)
      end

      teardown do
        ENV.delete 'MINITEST_SUBJECTIVE'
        Subjective.enabled = false
      end

      test 'is loaded with the gem when rails is already loaded' do
        refute_subprocess_output <<~RUBY, preload: 'rails'
          warn "Rails not loaded" unless defined?(Minitest::Subjective::Railtie)
        RUBY
      end

      test 'is not loaded, and rails is not pulled in, when rails is not loaded' do
        refute_subprocess_output <<~RUBY
          warn "Railtie loaded" if defined?(Minitest::Subjective::Railtie)
          warn "Rails loaded" if defined?(Rails::Railtie)
        RUBY
      end

      test 'is ordered before Rails sets up the main autoloader' do
        assert_equal :setup_main_autoloader, @initializer.before
      end

      test 'starts coverage only when the env var is set' do
        @coverage_mock.expect :start, true, [:all]
        Subjective.stub :coverage, @coverage_mock do
          @initializer.block.call
        end

        assert_raises MockExpectationError do
          @coverage_mock.verify
        end

        ENV['MINITEST_SUBJECTIVE'] = '1'
        Subjective.stub :coverage, @coverage_mock do
          @initializer.block.call
        end

        assert_mock @coverage_mock
      end

      test 'starts coverage when the flag was seen before rails booted' do
        Subjective.enabled = true
        @coverage_mock.expect :start, true, [:all]
        Subjective.stub :coverage, @coverage_mock do
          @initializer.block.call
        end

        assert_mock @coverage_mock
      end

      private

      def refute_subprocess_output(...)
        assert_empty capture_output_of(...).last
      end

      def capture_output_of(expression, preload: nil)
        capture_subprocess_io do
          system Hash('RUBYOPT' => nil),
                 RbConfig.ruby,
                 '-rbundler/setup',
                 *Array(preload).compact.collect { "-r#{it}" },
                 '-rminitest/subjective',
                 '-I', File.expand_path('../../../lib', __dir__),
                 '-e', expression
        end
      end
    end
  end
end
