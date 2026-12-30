# frozen_string_literal: true

module Minitest
  module Subjective
    class Project # :nodoc:
      def initialize(root = Pathname.pwd)
        @root = root
      end

      def depends_on?(name)
        dependencies.any? { it.name == name }
      end

      private

      attr_reader :root

      def dependencies
        gemspecs.any? ? gemspecs.flat_map(&:runtime_dependencies) : gemfile_dependencies
      end

      def gemspecs
        @gemspecs ||= root.glob('*.gemspec').filter_map { Gem::Specification.load(it.to_s) }
      end

      def gemfile_dependencies
        return [] unless defined?(Bundler)

        Bundler.definition.current_dependencies
      rescue Bundler::GemfileNotFound
        []
      end
    end
  end
end
