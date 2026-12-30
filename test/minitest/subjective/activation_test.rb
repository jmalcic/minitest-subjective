# frozen_string_literal: true

require 'test_helper'

module Minitest
  module Subjective
    class ActivationTest < Minitest::Test
      teardown do
        ENV.delete 'MINITEST_SUBJECTIVE'
        Subjective.enabled = false
      end

      test 'is enabled by the env var' do
        %w[1 true].each do |value|
          ENV['MINITEST_SUBJECTIVE'] = value

          assert_predicate Subjective, :enabled?
        end
      end

      test 'is not enabled by a missing, empty or false env var' do
        [nil, '', '0', 'false', 'FALSE'].each do |value|
          ENV['MINITEST_SUBJECTIVE'] = value

          refute_predicate Subjective, :enabled?
        end
      end

      test 'is enabled explicitly whatever the env var' do
        ENV['MINITEST_SUBJECTIVE'] = '0'
        Subjective.enable!

        assert_predicate Subjective, :enabled?
      end
    end
  end
end
