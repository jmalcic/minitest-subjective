# frozen_string_literal: true

require 'test_helper'
require 'bundler'
require 'minitest/subjective/project'

module Minitest
  module Subjective
    class ProjectTest < Minitest::Test
      FakeDefinition = Struct.new(:current_dependencies)

      test 'counts runtime dependencies of a gem' do
        with_gemspec "spec.add_dependency 'zeitwerk'" do |project|
          assert project.depends_on?('zeitwerk')
          refute project.depends_on?('rails')
        end
      end

      test 'does not count development dependencies of a gem, even if in the Gemfile' do
        with_gemspec "spec.add_development_dependency 'zeitwerk'" do |project|
          with_gemfile_dependencies 'zeitwerk' do
            refute project.depends_on?('zeitwerk')
          end
        end
      end

      test 'counts Gemfile dependencies when there is no gemspec' do
        Pathname.mktmpdir do |dir|
          with_gemfile_dependencies 'zeitwerk' do
            assert Project.new(dir).depends_on?('zeitwerk')
            refute Project.new(dir).depends_on?('rails')
          end
        end
      end

      test 'has no dependencies without a gemspec or Gemfile' do
        Pathname.mktmpdir do |dir|
          Bundler.stub :definition, -> { raise Bundler::GemfileNotFound } do
            refute Project.new(dir).depends_on?('zeitwerk')
          end
        end
      end

      private

      def with_gemfile_dependencies(*names, &)
        Bundler.stub(:definition, FakeDefinition.new(names.map { Gem::Dependency.new(_1) }), &)
      end

      def with_gemspec(dependency)
        Pathname.mktmpdir do |dir|
          dir.join('fixture.gemspec').write(<<~RUBY)
            Gem::Specification.new do |spec|
              spec.name = 'fixture'
              spec.version = '0.1.0'
              #{dependency}
            end
          RUBY
          yield Project.new(dir)
        end
      end
    end
  end
end
