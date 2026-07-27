# frozen_string_literal: true

require 'test_helper'
require 'tempfile'

module Minitest
  module Subjective
    class FileResult
      class LineStatistics
        class SerializationTest < Minitest::Test
          setup do
            @line_hits = [LineHits.from_pair(1, 3), LineHits.from_pair(3, 0)]
            @line_statistics = LineStatistics.new(@line_hits)
            @line_hits_with_untracked_lines = [LineHits.from_pair(2, 1)]
            @line_statistics_with_untracked_lines = LineStatistics.new(@line_hits_with_untracked_lines)
          end

          test 'serialize returns a positional array indexed by line number' do
            with_file "line1\nline2\nline3\n" do |path|
              assert_equal [nil, 3, nil, 0], @line_statistics.serialize(path)
            end
          end

          test 'serialize fills untracked lines with nil' do
            with_file "a\nb\nc\nd\n" do |path|
              assert_equal [nil, nil, 1, nil, nil], @line_statistics_with_untracked_lines.serialize(path)
            end
          end

          private

          def with_file(content)
            Tempfile.create(%w[serialization .rb]) do |f|
              f.write(content)
              f.flush
              yield f.path
            end
          end
        end
      end
    end
  end
end
