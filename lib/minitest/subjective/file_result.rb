# frozen_string_literal: true

require 'minitest/subjective/file_result/branch_statistics'
require 'minitest/subjective/file_result/line_statistics'
require 'minitest/subjective/file_result/method_statistics'

module Minitest
  module Subjective
    class FileResult # :nodoc:
      attr_reader :path, :line_statistics, :branch_statistics, :method_statistics

      def self.from_result(path, modes)
        BranchStatistics.from_hash(modes.to_h[:branches].to_h).then do |branches|
          new(path, line_statistics: LineStatistics.from_hash(modes.to_h[:lines].to_a, branches:),
                    branch_statistics: branches,
                    method_statistics: MethodStatistics.from_hash(modes.to_h[:methods].to_h, branches:),
                    measured: !modes.nil?)
        end
      end

      def initialize(path, line_statistics:, branch_statistics: nil, method_statistics: nil, measured: true)
        @path = path
        @line_statistics = line_statistics
        @branch_statistics = branch_statistics
        @method_statistics = method_statistics
        @measured = measured
      end

      def +(other)
        return self unless other

        self.class.new(@path, line_statistics: line_statistics + other.line_statistics,
                              branch_statistics: branch_statistics && (branch_statistics + other.branch_statistics),
                              method_statistics: method_statistics && (method_statistics + other.method_statistics),
                              measured: measured? && other.measured?)
      end

      def -(other)
        return self unless other

        self.class.new(@path, line_statistics: line_statistics - other.line_statistics,
                              branch_statistics: branch_statistics && (branch_statistics - other.branch_statistics),
                              method_statistics: method_statistics && (method_statistics - other.method_statistics),
                              measured: measured? && other.measured?)
      end

      def measured? = @measured

      def blank?
        line_statistics.nil?
      end

      def to_s = Formatter.new(self).render

      def covered?
        line_statistics.covered? && method_statistics.covered? if measured?
      end

      def ==(other)
        other && line_statistics == other.line_statistics && method_statistics == other.method_statistics
      end
    end
  end
end
