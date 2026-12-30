# frozen_string_literal: true

require 'json'
require 'minitest/subjective/resultset_formatter'

module Minitest
  module Subjective
    class Reporter < Minitest::Reporter # :nodoc:
      attr_accessor :results

      def initialize(io = $stdout, options = {})
        super
        self.results = {}
      end

      def record(result)
        merge_result(result)
      end

      def report
        results.each do |subject_name, result|
          io.puts
          io.puts "Coverage for #{subject_name}:"
          io.puts coverage_headline_for(result)
          io.puts result.to_s if result.covered? == false
        end

        write_resultset
        report_loaded_untested
        report_not_loaded
      end

      private

      def write_resultset
        return unless Subjective.output_resultset

        Subjective.resultset_path.parent.mkpath
        Subjective.resultset_path.write(JSON.generate(resultset))
      end

      def report_loaded_untested
        return if loaded_untested_paths.empty?

        io.puts
        io.puts colors.format(:gray) { "Loaded but not tested (#{loaded_untested_paths.size}):" }
        loaded_untested_paths.each do |file|
          io.puts "  #{file.relative_path_from(Pathname.pwd)}"
        end
      end

      def report_not_loaded
        return if paths_not_loaded.empty?

        io.puts
        io.puts colors.format(:gray) { "Not loaded by tests (#{paths_not_loaded.size}):" }
        paths_not_loaded.each do |file|
          io.puts "  #{file.relative_path_from(Pathname.pwd)}"
        end
      end

      def tested_paths
        Pathname.glob(results.values.filter_map(&:path))
      end

      def loaded_untested_paths
        Subjective.covered_project_files - tested_paths
      end

      def paths_not_loaded
        Subjective.all_source_files - Subjective.covered_project_files
      end

      def coverage_headline_for(result)
        case result.covered?
        when true then colors.format(:green) { 'All covered!' }
        when false then colors.format(:red) { 'Coverage missing!' }
        when nil then colors.format(:gray) { 'Not measured!' }
        end
      end

      def colors
        @colors ||= Formatter::Colors.new
      end

      def merge_result(result)
        with_subject_name_for(result) do |subject_name|
          results[subject_name] ||= Subjective.load_results[subject_name] || result.load_result
          results[subject_name] = if results[subject_name]
                                    results[subject_name] + result.coverage_result
                                  else
                                    result.coverage_result
                                  end
        end
      end

      def with_subject_name_for(result)
        CaseInquirer.new(result.klass).tap do |inquirer|
          next unless inquirer.subject_file

          yield inquirer.subject_name
        end
      end

      def resultset(at: timestamp)
        results.select { |_subject_name, result| result.path && result.measured? }
               .transform_values { |result| { 'coverage' => ResultsetFormatter.new(result).render, 'timestamp' => at } }
      end

      def timestamp
        Process.clock_gettime(Process::CLOCK_REALTIME).to_i
      end
    end
  end
end
