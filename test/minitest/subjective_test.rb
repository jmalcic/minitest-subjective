# frozen_string_literal: true

require 'test_helper'

module Minitest
  class SubjectiveTest < Minitest::Test
    module Paths
      module Tests
        include Declarative

        test 'source paths auto-detects conventional directories' do
          Dir.stub :exist?, -> { _1.end_with?('/lib') } do
            assert_equal [Pathname.pwd.join('lib')], Subjective.source_paths
          end
        end

        test 'source paths can be configured' do
          Pathname.mktmpdir do |dir|
            dir.join('custom/path').mkpath
            Subjective.source_paths = [dir.join('custom/path').to_s]

            assert_equal [dir.join('custom/path')], Subjective.source_paths
          end
        end

        test 'covered project files returns project files from coverage result' do
          Pathname.mktmpdir do |dir|
            dir.join('foo.rb').write('')
            dir.join('bar.rb').write('')
            @mock.expect :running?, true
            @mock.expect :peek_result,
                         { dir.join('foo.rb').to_s => { lines: [1] }, dir.join('bar.rb').to_s => { lines: [2] } }

            Subjective.source_paths = [dir.to_s]

            Subjective.stub :coverage, @mock do
              assert_equal ['/project/lib/foo.rb'], Subjective.covered_project_files
            end

            assert_equal [dir / 'bar.rb', dir / 'foo.rb'], Subjective.all_source_files
          end

          assert_mock @mock
        end

        test 'covered project files includes files loaded before coverage started' do
          Pathname.mktmpdir do |dir|
            dir.join('preloaded.rb').write('')
            require dir.join('preloaded.rb').to_s

            @mock.expect :running?, true
            @mock.expect :peek_result, {}

            Subjective.source_paths = [dir.to_s]

            Subjective.stub :coverage, @mock do
              assert_equal [dir.join('preloaded.rb')], Subjective.covered_project_files
            end
          end

          assert_mock @mock
        end

        test 'covered project files empty when coverage is not running' do
          @mock.expect :running?, false

          Subjective.stub :coverage, @mock do
            assert_predicate Subjective.covered_project_files, :empty?
          end

          assert_mock @mock
        end

        test 'all source files globs ruby files under source paths' do
          Pathname.mktmpdir do |dir|
            dir.join('foo.rb').write('')
            dir.join('bar.rb').write('')
            Subjective.source_paths = [dir]

            assert_equal [dir / 'bar.rb', dir / 'foo.rb'], Subjective.all_source_files
          end
        end

        test 'resultset path defaults to Simplecov default' do
          assert_equal Pathname.pwd / 'coverage' / '.resultset.json', Subjective.resultset_path
        end

        test 'resultset path can be configured' do
          Pathname.mktmpdir do |dir|
            Subjective.resultset_path = dir.join('custom.json').to_s

            assert_equal dir.join('custom.json'), Subjective.resultset_path
          end
        end

        test 'output resultset defaults to false' do
          refute Subjective.output_resultset
        end

        test 'output resultset can be configured' do
          Subjective.output_resultset = true

          assert Subjective.output_resultset
        end
      end
    end

    class TestFake < Test
    end

    Fake = Struct.new

    setup do
      @mock = Mock.new(Coverage)
      @load_result = { __FILE__ => { lines: [1, 2] } }
      @autoload_result = { __FILE__ => { lines: [1, 2] } }
      @baseline_result = { __FILE__ => { lines: [3, 5] } }
      @final_result = { __FILE__ => { lines: [9, 18] } }
    end

    teardown do
      Subjective.load_results = {}
      Subjective.baselines = {}
      Subjective.source_paths = nil
      Subjective.resultset_path = nil
      Subjective.output_resultset = false
      Subjective.enabled = false
    end

    test 'has a version number' do
      refute_empty ::Minitest::Subjective::VERSION
    end

    test 'starts coverage' do
      Subjective.enabled = true
      @mock.expect :start, nil, [:all]
      @mock.expect :running?, false
      Subjective.stub :coverage, @mock do
        Subjective.start_coverage
      end

      assert_mock @mock
    end

    test 'does not start coverage unless enabled' do
      @mock.expect :running?, false
      Subjective.stub :coverage, @mock do
        Subjective.start_coverage
      end

      assert_raises(MockExpectationError) { @mock.verify }
    end

    test 'does not start coverage if running' do
      Subjective.enabled = true
      @mock.expect :running?, true
      Subjective.stub :coverage, @mock do
        Subjective.start_coverage
      end

      assert_mock @mock
    end

    test 'records load' do
      @mock.expect :peek_result, @load_result
      Subjective.stub :coverage, @mock do
        Subjective.record_load_for Fake
      end

      assert_mock @mock
      assert_equal Subjective::FileResult.from_result(__FILE__, @autoload_result[__FILE__]),
                   Subjective.load_results[Fake.name]
    end

    test 'records autoload' do
      @mock.expect :peek_result, @autoload_result
      Subjective.stub :coverage, @mock do
        Subjective.record_autoload_for Fake.name, __FILE__
      end

      assert_mock @mock
      assert_equal Subjective::FileResult.from_result(__FILE__, @autoload_result[__FILE__]),
                   Subjective.load_results[Fake.name]
    end

    test 'records baselines' do
      @mock.expect :peek_result, @baseline_result
      Subjective.stub :coverage, @mock do
        Subjective.record_baseline_for TestFake
      end

      assert_mock @mock
      assert Subjective.baselines.key?(Fake.name)
      assert_equal Subjective::FileResult.from_result(__FILE__, @baseline_result[__FILE__]),
                   Subjective.baselines[Fake.name]
    end

    test 'returns coverage for a subject' do
      @mock.expect :running?, true
      @mock.expect :peek_result, @final_result

      Subjective.stub :coverage, @mock do
        assert_equal Subjective::FileResult.from_result(__FILE__, @final_result[__FILE__]),
                     Subjective.coverage_for(Fake)
      end
    end

    test 'returns nil when coverage is not running' do
      @mock.expect :running?, false

      Subjective.stub :coverage, @mock do
        assert_nil Subjective.coverage_for(Fake)
      end
    end

    test 'subtracts baseline from coverage' do
      @mock.expect :peek_result, @baseline_result
      @mock.expect :running?, true
      @mock.expect :peek_result, @final_result
      Subjective.stub :coverage, @mock do
        Subjective.record_baseline_for TestFake

        assert_equal Subjective::FileResult.from_result(__FILE__, lines: [6, 13]), Subjective.coverage_for(Fake)
      end
    end
  end
end
