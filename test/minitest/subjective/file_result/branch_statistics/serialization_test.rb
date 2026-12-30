# frozen_string_literal: true

require 'test_helper'
require 'json'

module Minitest
  module Subjective
    class FileResult
      class BranchStatistics
        class SerializationTest < Minitest::Test
          setup do
            @if = [:if, 0, 5, 2, 5, 15]
            @then = [:then, 1, 5, 6, 5, 9]
            @else = [:else, 2, 5, 10, 5, 15]
            @conditional = ConditionalHits.from_pair(@if, [[@then, 2], [@else, 1]])
            @branch_statistics = BranchStatistics.new([@conditional])
          end

          test 'to_json produces a nested hash keyed by JSON-encoded key arrays' do
            assert_equal 2, parsed_serialized_branch_statistics.dig(@if.to_json, @then.to_json)
            assert_equal 1, parsed_serialized_branch_statistics.dig(@if.to_json, @else.to_json)
          end

          test 'to_json returns an empty object when there are no branches' do
            assert_equal '{}', BranchStatistics.new([]).to_json
          end

          private

          def parsed_serialized_branch_statistics
            JSON.parse(@branch_statistics.to_json)
          end
        end
      end
    end
  end
end
