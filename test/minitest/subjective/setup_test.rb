# frozen_string_literal: true

require 'test_helper'

module Minitest
  module Subjective
    class SetupTest < Minitest::Test
      FIXTURE_GEMSPEC = <<~RUBY
        Gem::Specification.new do |spec|
          spec.name = 'fixture'
          spec.version = '0.1.0'
          %<dependency>s
        end
      RUBY

      test 'waits for the project loader when zeitwerk is a runtime dependency' do
        refute_subprocess_output <<~RUBY, '--subjective'
          require 'minitest/subjective/setup'
          warn "Coverage running" if Coverage.running?
          require 'zeitwerk'
          Zeitwerk::Loader.new.tap do |loader|
            loader.push_dir('lib')
            loader.setup
          end
          warn "Coverage not running" unless Coverage.running?
        RUBY
      end

      test 'starts coverage straight away when zeitwerk is only a development dependency' do
        refute_subprocess_output <<~RUBY, '--subjective', development_dependency: true
          require 'minitest/subjective/setup'
          warn "Coverage not running" unless Coverage.running?
          require 'zeitwerk'
          Zeitwerk::Loader.new.tap do |loader|
            loader.push_dir('lib')
            loader.setup
          end
          warn "Coverage not running" unless Coverage.running?
        RUBY
      end

      test 'never starts coverage unless enabled' do
        refute_subprocess_output <<~RUBY
          require 'minitest/subjective/setup'
          warn "Coverage running" if Coverage.running?
          require 'zeitwerk'
          Zeitwerk::Loader.new.tap do |loader|
            loader.push_dir('lib')
            loader.setup
          end
          warn "Coverage running" if Coverage.running?
        RUBY
        refute_subprocess_output <<~RUBY, development_dependency: true
          require 'minitest/subjective/setup'
          warn "Coverage running" if Coverage.running?
          require 'zeitwerk'
          Zeitwerk::Loader.new.tap do |loader|
            loader.push_dir('lib')
            loader.setup
          end
          warn "Coverage running" if Coverage.running?
        RUBY
      end

      test 'measures files autoloaded later when the project loader is already set up' do
        refute_subprocess_output <<~RUBY, '--subjective'
          require 'zeitwerk'
          Zeitwerk::Loader.new.tap do |loader|
            loader.push_dir('lib')
            loader.setup
          end
          require 'minitest/subjective/setup'
          Fixture
          warn "Autoloaded file not measured" unless Coverage.peek_result.key?(File.realpath('lib/fixture.rb'))
        RUBY
      end

      private

      def refute_subprocess_output(...)
        assert_empty capture_output_of(...).last
      end

      def capture_output_of(script, *args, development_dependency: false)
        with_project(development_dependency:) do |dir|
          capture_subprocess_io do
            system Hash('RUBYOPT' => nil,
                        'MINITEST_SUBJECTIVE' => nil,
                        'BUNDLE_GEMFILE' => File.expand_path('../../../Gemfile', __dir__)),
                   RbConfig.ruby, '-rbundler/setup', '-rcoverage', '-I', File.expand_path('../../../lib', __dir__),
                   '-e', script, '--', *args, chdir: dir.to_s
          end
        end
      end

      def with_project(development_dependency: false)
        Pathname.mktmpdir do |dir|
          dir.join('lib').mkpath
          dir.join('lib/fixture.rb').write(<<~RUBY)
            module Fixture; end
          RUBY
          dir.join('fixture.gemspec')
             .write(format(FIXTURE_GEMSPEC,
                           dependency: "spec.add_#{'development_' if development_dependency}dependency 'zeitwerk'"))
          yield dir
        end
      end
    end
  end
end
