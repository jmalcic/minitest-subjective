# frozen_string_literal: true

require 'zeitwerk'
require 'minitest/subjective'

module Minitest
  module Subjective
    module ZeitwerkLoaderExtension # :nodoc:
      def initialize(...)
        super
        start_coverage_on_setup
      end

      def start_coverage_on_setup
        on_setup { Subjective.start_coverage if Subjective.source_dirs?(dirs) }
      end
    end
  end
end

Zeitwerk::Loader.prepend(Minitest::Subjective::ZeitwerkLoaderExtension)
Zeitwerk::Registry.loaders.each(&:start_coverage_on_setup)
