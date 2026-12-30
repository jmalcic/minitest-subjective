# frozen_string_literal: true

require 'test_helper'
require 'minitest/subjective/zeitwerk'

module Minitest
  module Subjective
    class ZeitwerkTest < Minitest::Test
      setup do
        Subjective.enabled = true
        @coverage_mock = Minitest::Mock.new(Coverage)
      end

      teardown do
        Subjective.source_paths = nil
        Subjective.enabled = false
      end

      test 'starts coverage when a loader for project source is set up, before anything is loaded' do
        with_loader do |dir, loader|
          Subjective.source_paths = [dir]
          @coverage_mock.expect :start, true do
            $LOADED_FEATURES.grep(/zeitwerk_hook_fixture/).none?
          end

          Subjective.stub :coverage, @coverage_mock do
            loader.setup
          end
        end

        assert_mock @coverage_mock
      end

      test 'does not start coverage for loaders outside the project source' do
        with_loader do |dir, loader|
          Subjective.source_paths = [dir.join('elsewhere')]
          @coverage_mock.expect :start, true, [:all]

          Subjective.stub :coverage, @coverage_mock do
            loader.setup
          end
        end

        assert_raises MockExpectationError do
          @coverage_mock.verify
        end
      end

      test 'treats directories nested under a source path as project source' do
        with_tmpdir do |dir|
          Subjective.source_paths = [dir.parent]

          assert Subjective.source_dirs?([dir.to_s])
          refute Subjective.source_dirs?([dir.parent.parent.to_s])
        end
      end

      private

      def with_tmpdir
        Pathname.mktmpdir do |dir|
          dir.join('zeitwerk_hook_fixture.rb').write(<<~RUBY)
            module ZeitwerkHookFixture; end
          RUBY
          yield dir
        ensure
          Object.send(:remove_const, :ZeitwerkHookFixture) if Object.const_defined?(:ZeitwerkHookFixture, false)
        end
      end

      def with_loader
        with_tmpdir do |dir|
          Zeitwerk::Loader.new.then do |loader|
            loader.push_dir(dir.to_s)
            yield dir, loader
          ensure
            loader.unregister
          end
        end
      end
    end
  end
end
