# frozen_string_literal: true

require 'test_helper'

module Minitest
  module Subjective
    class ReporterTest < Minitest::Test
      module Uncovered
        module Tests
          include Declarative

          test 'reports loaded but untested files' do
            Pathname.mktmpdir do |dir|
              dir.join('tested.rb').write('')
              dir.join('untested.rb').write('')
              Subjective.source_paths = [dir]
              4.times do
                @coverage_mock.expect :running?, true
                @coverage_mock.expect :peek_result, { dir.join('tested.rb').to_s => { lines: [1] },
                                                      dir.join('untested.rb').to_s => { lines: [1] } }
              end
              @reporter.results[inquirer.subject_name] = file_result_from(dir.join('tested.rb'), hits: 1)
              @reporter.record(FakeResult.new(TestFake, file_result_from(dir.join('tested.rb'), hits: 7)))
              Subjective.stub :coverage, @coverage_mock do
                @reporter.report
              end

              assert_mock @coverage_mock
            end

            assert_match Regexp.new('Loaded but not tested \(1\):.*untested.rb', 'm'), @io.string
          end

          test 'omits loaded but not tested section when all covered files have tests' do
            Pathname.mktmpdir do |dir|
              dir.join('tested.rb').write('')
              Subjective.source_paths = [dir]
              2.times do
                @coverage_mock.expect :running?, true
                @coverage_mock.expect :peek_result, { dir.join('tested.rb').to_s => { lines: [1] } }
              end
              @reporter.results[inquirer.subject_name] = file_result_from(dir.join('tested.rb'), hits: 1)
              @reporter.record(FakeResult.new(TestFake, file_result_from(dir.join('tested.rb'), hits: 7)))
              Subjective.stub :coverage, @coverage_mock do
                @reporter.report
              end

              assert_mock @coverage_mock
            end

            refute_match 'Loaded but not tested', @io.string
          end

          test 'reports not loaded files' do
            Pathname.mktmpdir do |dir|
              dir.join('tested.rb').write('')
              dir.join('not_loaded.rb').write('')
              Subjective.source_paths = [dir]
              4.times do
                @coverage_mock.expect :running?, true
                @coverage_mock.expect :peek_result, { dir.join('tested.rb').to_s => { lines: [1] } }
              end
              @reporter.results[inquirer.subject_name] = file_result_from(dir.join('tested.rb'), hits: 1)
              @reporter.record(FakeResult.new(TestFake, file_result_from(dir.join('tested.rb'), hits: 7)))
              Subjective.stub :coverage, @coverage_mock do
                @reporter.report
              end

              assert_mock @coverage_mock
            end

            assert_match Regexp.new('Not loaded by tests \(1\).*not_loaded\.rb', 'm'), @io.string
          end

          test 'omits not loaded section when all source files are loaded' do
            Pathname.mktmpdir do |dir|
              dir.join('tested.rb').write('')
              Subjective.source_paths = [dir]
              2.times do
                @coverage_mock.expect :running?, true
                @coverage_mock.expect :peek_result, { dir.join('tested.rb').to_s => { lines: [1] } }
              end
              @reporter.results[inquirer.subject_name] = file_result_from(dir.join('tested.rb'), hits: 1)
              @reporter.record(FakeResult.new(TestFake, file_result_from(dir.join('tested.rb'), hits: 7)))
              Subjective.stub :coverage, @coverage_mock do
                @reporter.report
              end

              assert_mock @coverage_mock
            end

            refute_match 'Not loaded by tests', @io.string
          end
        end
      end

      module Unmeasured
        module Tests
          include Declarative

          test 'reports files that were never measured instead of calling them covered' do
            @reporter.results[inquirer.subject_name] = Subjective::FileResult.from_result(inquirer.subject_file, nil)
            @reporter.report

            assert_match 'Not measured!', @io.string
            refute_match 'All covered!', @io.string
          end

          test 'omits never-measured files from the resultset' do
            Subjective.output_resultset = true

            Pathname.mktmpdir do |dir|
              Subjective.resultset_path = dir.join('custom.json')
              @reporter.results[inquirer.subject_name] = Subjective::FileResult.from_result(inquirer.subject_file, nil)
              @reporter.report

              assert_empty JSON.parse(File.read(dir.join('custom.json')))
            end
          end
        end
      end

      include Uncovered::Tests
      include Unmeasured::Tests

      setup do
        @io = StringIO.new
        @reporter = Subjective::Reporter.new(@io, {})
        @test_case = TestFake
        @coverage_mock = Mock.new(Coverage)
      end

      teardown do
        Subjective.load_results = {}
        Subjective.source_paths = nil
        Subjective.resultset_path = nil
        Subjective.output_resultset = false
      end

      FakeResult = Struct.new(:klass, :coverage_result, :load_result)

      Dummy = Struct.new

      Fake = Struct.new

      class TestFake < Test
      end

      class TestMissing < Test
      end

      test 'records coverage when subject file exists' do
        @reporter.results[inquirer.subject_name] = file_result_from(hits: 10)

        @reporter.record(FakeResult.new(TestFake, file_result_from(hits: 3)))

        assert_hits 13, @reporter.results[inquirer.subject_name]
      end

      test 'does nothing when subject file is nil' do
        @test_case = TestMissing

        assert_nil inquirer.subject_file

        @reporter.results[inquirer.subject_name] = file_result_from('does_not_matter.rb', hits: 10)
        @reporter.record(FakeResult.new(TestMissing, file_result_from('does_not_matter.rb', hits: 3)))

        assert_hits 10, @reporter.results[inquirer.subject_name]
      end

      test 'seeds from eager load_result when missing in results' do
        Subjective.load_results[inquirer.subject_name] = file_result_from(hits: 100)

        @reporter.record(FakeResult.new(TestFake, file_result_from(hits: 7)))

        assert_hits 107, @reporter.results[inquirer.subject_name]
      end

      test 'stores coverage_result when results were empty' do
        @reporter.record(FakeResult.new(TestFake, file_result_from(hits: 107)))

        assert_hits 107, @reporter.results[inquirer.subject_name]
      end

      test 'accumulates coverage_result onto an existing results entry' do
        @reporter.results[inquirer.subject_name] = file_result_from(hits: 1)

        @reporter.record(FakeResult.new(TestFake, file_result_from(hits: 7)))

        assert_hits 8, @reporter.results[inquirer.subject_name]
      end

      test 'reports coverage' do
        assert_empty @io.string
        @reporter.results[inquirer.subject_name] = file_result_from(hits: 1)
        @reporter.record(FakeResult.new(TestFake, file_result_from(hits: 7)))
        @reporter.report

        assert_match 'Coverage for Minitest::Subjective::ReporterTest::Fake:', @io.string
      end

      test 'writes the resultset when enabled' do
        Subjective.output_resultset = true

        Pathname.mktmpdir do |dir|
          Dir.chdir(dir) do
            @reporter.results[inquirer.subject_name] = file_result_from(hits: 7)
            @reporter.report

            assert_equal [inquirer.subject_file],
                         JSON.parse(File.read('coverage/.resultset.json')).dig(inquirer.subject_name, 'coverage').keys
          end
        end
      end

      test 'does not write the resultset when disabled' do
        Pathname.mktmpdir do |dir|
          Dir.chdir(dir) do
            @reporter.results[inquirer.subject_name] = file_result_from(hits: 7)
            @reporter.report

            refute_path_exists 'coverage/.resultset.json'
          end
        end
      end

      test 'writes the resultset to the configured path' do
        Subjective.output_resultset = true

        Pathname.mktmpdir do |dir|
          Subjective.resultset_path = dir.join('custom.json')
          @reporter.results[inquirer.subject_name] = file_result_from(hits: 7)
          @reporter.report

          assert_equal [inquirer.subject_file],
                       JSON.parse(File.read(dir.join('custom.json'))).dig(inquirer.subject_name, 'coverage').keys
        end
      end

      private

      def inquirer
        Subjective::CaseInquirer.new(@test_case)
      end

      def file_result_from(path = inquirer.subject_file, hits:)
        Subjective::FileResult.from_result(path,
                                           branches: {},
                                           lines: [hits],
                                           methods: { [Dummy, :bar, 1, 2, 3, 4] => hits })
      end

      def assert_hits(hits, actual)
        assert_equal hits, actual.line_statistics.lines.values.flat_map(&:hits).sum
      end
    end
  end
end
