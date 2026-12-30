# frozen_string_literal: true

require 'coverage'
require 'forwardable'
require 'pathname'
require 'minitest'

require 'minitest/subjective/version'
require 'minitest/subjective/case_inquirer'
require 'minitest/subjective/file_result'
require 'minitest/subjective/formatter'
require 'minitest/subjective/reporter'
require 'minitest/subjective/result_extensions'
require 'minitest/subjective/test_extensions'

module Minitest # :nodoc:
  # = \Subjective
  module Subjective
    class << self
      private

      def coverage
        Coverage
      end

      def file_result_for(path)
        FileResult.from_result(path, coverage.peek_result[path])
      end

      def result_files
        Pathname.glob(coverage.peek_result.keys | $LOADED_FEATURES)
      end
    end

    def self.cattr_accessor(name) # :nodoc:
      (class << self; self; end).attr_accessor name
    end

    cattr_accessor :load_results
    cattr_accessor :baselines
    cattr_accessor :output_resultset
    cattr_accessor :enabled
    @load_results = {}
    @baselines = {}
    @output_resultset = false
    @enabled = false

    def self.enable!
      self.enabled = true
    end

    def self.enabled?
      enabled || ENV.key?('MINITEST_SUBJECTIVE') || ARGV.include?('--subjective')
    end

    def self.source_paths
      @source_paths ||= Pathname.pwd.glob(%w[lib app src]).select(&:exist?)
    end

    def self.source_paths=(paths)
      if paths.nil?
        @source_paths = nil
        return
      end

      @source_paths = Pathname.glob(paths)
    end

    def self.resultset_path
      @resultset_path ||= Pathname.pwd / 'coverage' / '.resultset.json'
    end

    def self.resultset_path=(path)
      @resultset_path = path.nil? ? nil : Pathname.new(path)
    end

    def self.covered_project_files
      return [] unless coverage.running?

      all_source_files & result_files
    end

    def self.all_source_files
      source_paths.collect_concat { _1.glob('**/*.rb') }
    end

    def self.start_coverage
      return unless enabled?

      coverage.start(:all) unless coverage.running?
    end

    def self.source_dirs?(dirs)
      dirs.any? { |dir| Pathname(dir).ascend.any? { source_paths.include?(_1) } }
    end

    def self.record_autoload_for(klass, path = nil)
      load_results[klass] ||= file_result_for(path)
    end

    def self.record_load_for(klass, _path = nil)
      CaseInquirer.new(klass).tap do |inquirer|
        load_results[inquirer.subject_name] ||= file_result_for(inquirer.subject_file)
      end
    end

    def self.record_baseline_for(klass)
      CaseInquirer.new(klass).tap do |inquirer|
        baselines[inquirer.subject_name] = file_result_for(inquirer.subject_file)
      end
    end

    def self.load_result_for(klass)
      CaseInquirer.new(klass).then do |inquirer|
        load_results[inquirer.subject_name]
      end
    end

    def self.coverage_for(klass)
      CaseInquirer.new(klass).then do |inquirer|
        next unless coverage.running?

        file_result_for(inquirer.subject_file) - baselines[inquirer.subject_name]
      end
    end
  end
end

Minitest.load :subjective if Minitest.respond_to?(:load) && !Minitest.respond_to?(:plugin_subjective_init)

require 'minitest/subjective/railtie' if defined?(Rails::Railtie)
