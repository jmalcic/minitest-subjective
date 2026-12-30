# frozen_string_literal: true

require 'test_helper'

module Minitest
  class SubjectivePluginTest < Minitest::Test
    setup do
      @output = StringIO.new(''.encode('UTF-8'))
      @custom_reporter = Minitest::Reporter.new(@output)
    end

    teardown do
      Subjective.output_resultset = false
      Subjective.resultset_path = nil
      Subjective.instance_variable_set(:@enabled, false)
    end

    test 'appends reporter' do
      with_plugin '--subjective' do
        refute_empty Minitest.reporter.reporters.grep(Subjective::Reporter)
      end
    end

    test 'keeps summary reporter' do
      with_plugin '--subjective' do
        refute_empty Minitest.reporter.reporters.grep(Minitest::SummaryReporter)
      end
    end

    test 'keeps progress reporter' do
      with_plugin '--subjective' do
        refute_empty Minitest.reporter.reporters.grep(Minitest::ProgressReporter)
      end
    end

    test 'keeps non-default reporters' do
      with_plugin '--subjective', initial_reporters: [@custom_reporter] do
        assert_includes Minitest.reporter.reporters, @custom_reporter
      end
    end

    test 'does not add reporter unless option enabled' do
      with_plugin do
        assert_empty Minitest.reporter.reporters.grep(Subjective::Reporter)
      end
    end

    test 'does not add reporter unless ENV var present' do
      ENV['MINITEST_SUBJECTIVE'] = '1'

      with_plugin do
        refute_empty Minitest.reporter.reporters.grep(Subjective::Reporter)
      end
      ENV.delete 'MINITEST_SUBJECTIVE'
    end

    test 'enables subjective mode as soon as the flag is parsed' do
      Minitest.process_args(%w[--subjective])

      assert_predicate Subjective, :enabled?
    end

    test 'does not enable subjective mode without the flag' do
      Minitest.process_args([])

      refute_predicate Subjective, :enabled?
    end

    test 'does not enable resultset output by default' do
      with_plugin '--subjective' do
        refute Subjective.output_resultset
      end
    end

    test 'enables resultset output when requested' do
      with_plugin '--subjective', '--resultset' do
        assert Subjective.output_resultset
      end
    end

    test 'keeps the default resultset path when none given' do
      with_plugin '--subjective', '--resultset' do
        assert_equal Pathname.pwd / 'coverage' / '.resultset.json', Subjective.resultset_path
      end
    end

    test 'configures a custom resultset path' do
      Pathname.mktmpdir do |dir|
        with_plugin '--subjective', "--resultset=#{dir.join('custom.json')}" do
          assert_equal dir.join('custom.json'), Subjective.resultset_path
        end
      end
    end

    test 'ignores resultset flag unless subjective mode is enabled' do
      with_plugin '--resultset' do
        refute Subjective.output_resultset
      end
    end

    private

    def baseline_reporters
      [Minitest::SummaryReporter.new(@output), Minitest::ProgressReporter.new(@output)]
    end

    def with_plugin(*args, initial_reporters: baseline_reporters)
      original_reporter = Minitest.reporter
      Minitest.reporter = Minitest::CompositeReporter.new(*initial_reporters)

      with_stubs do
        Minitest.plugin_subjective_init(Minitest.process_args(args))

        yield
      end
    ensure
      Minitest.reporter = original_reporter
    end

    def with_stubs(&block)
      Subjective::TestExtensions.stub :prepend_target, nil do
        Subjective::ResultExtensions.stub :prepend_target, nil do
          Subjective.stub :start_coverage, nil do
            Subjective.stub :record_load_for, true, &block
          end
        end
      end
    end
  end
end
