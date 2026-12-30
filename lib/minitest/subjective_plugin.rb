# frozen_string_literal: true

require 'minitest/subjective/activation'

module Minitest # :nodoc:
  class << self
    BASE_RUNNABLES = %w[Minitest::Test Minitest::Spec].freeze # :nodoc:

    private

    def add_zeitwerk_hooks
      return unless defined? ::Zeitwerk

      ::Zeitwerk::Registry.loaders.each do |loader|
        loader.on_load do |cpath, _value, abspath|
          next if Gem.path.any? { |path| abspath.start_with?("#{path}/") }

          Subjective.record_autoload_for(cpath, abspath)
        end
      end
    end

    def configure_resultset_with(options)
      return unless (value = options.dig(:subjective, :resultset))

      Subjective.output_resultset = true
      Subjective.resultset_path = value if value.is_a?(String)
    end

    def record_loaded_runnables
      Runnable.runnables
              .reject { |runnable| BASE_RUNNABLES.include?(runnable.name) }
              .each { |runnable| Subjective.record_load_for(runnable) }
    end

    def prepend_targets
      Subjective::ResultExtensions.prepend_target
      Subjective::TestExtensions.prepend_target
    end
  end

  module Subjective
    include Activation
  end

  def self.plugin_subjective_options(opts, options)
    opts.on '--subjective', 'Collect focused coverage for the test subjects.' do
      options[:subjective] ||= {}
      Subjective.enable!
    end
    opts.on '--resultset [RESULTSET_PATH]', 'Output a Simplecov-format resultset.' do |path|
      next unless options[:subjective]

      options[:subjective][:resultset] = path || true
    end
  end

  def self.plugin_subjective_init(options)
    return unless Subjective.enabled?

    require 'minitest/subjective'

    add_zeitwerk_hooks
    configure_resultset_with(options)
    Subjective.start_coverage
    prepend_targets
    record_loaded_runnables
    reporter << Subjective::Reporter.new
  end
end
