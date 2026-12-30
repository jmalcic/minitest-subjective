# frozen_string_literal: true

require 'test_helper'
require 'tempfile'
require 'json'

module Minitest
  module Subjective
    class ResultsetFormatterTest < Minitest::Test
      setup do
        @if = [:if, 0, 1, 0, 1, 4]
        @then = [:then, 1, 1, 0, 1, 2]
        @branches = { @if => { @then => 3, [:else, 2, 1, 2, 1, 4] => 0 } }
        @branch_statistics = FileResult::BranchStatistics.from_hash(@branches)
        @line_statistics = FileResult::LineStatistics.from_hash([2, 0], branches: @branch_statistics)
      end

      test 'render keys the result by the file path' do
        with_file 'a\n' do |path|
          assert_equal [path], parsed_serialized_resultset_for(path).keys
        end
      end

      test 'render produces lines as a positional array' do
        with_rendered 'a\nb\n' do |rendered|
          assert_equal [nil, 2, 0], rendered['lines']
        end
      end

      test 'render produces branches in nested SimpleCov key format' do
        with_rendered 'a\nb\n' do |rendered|
          assert_equal 3, rendered.dig('branches', @if.to_json, @then.to_json)
        end
      end

      test 'render produces an empty branches object when branch_statistics is nil' do
        with_file 'a\n' do |path|
          assert_empty parsed_serialized_resultset_for(path, branch_statistics: nil).dig(path, 'branches')
        end
      end

      private

      def with_rendered(content, **options)
        with_file(content) do |path|
          yield parsed_serialized_resultset_for(path, **options)[path]
        end
      end

      def parsed_serialized_resultset_for(path, **options)
        JSON.parse(JSON.generate(ResultsetFormatter.new(file_result_for(path, **options)).render))
      end

      def file_result_for(path, branch_statistics: @branch_statistics)
        FileResult.new(path, line_statistics: @line_statistics, branch_statistics:)
      end

      def with_file(content)
        Tempfile.create(%w[resultset_formatter .rb]) do |f|
          f.write(content)
          f.flush
          yield f.path
        end
      end
    end
  end
end
