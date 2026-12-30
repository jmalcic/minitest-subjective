# frozen_string_literal: true

require 'pathname'

module Minitest
  module Subjective
    class ResultsetFormatter # :nodoc:
      def initialize(result)
        @result = result
      end

      def render
        { result.path.to_s =>
          { 'lines' => result.line_statistics.serialize(result.path),
            'branches' => result.branch_statistics || FileResult::BranchStatistics.new([]) } }
      end

      private

      attr_reader :result
    end
  end
end
