# frozen_string_literal: true

require 'test_helper'
require_relative '../../rakelib/release_source'

class ReleaseSourceTest < Minitest::Test
  FakeFetcher = Struct.new(:specs, :errors) do
    def spec_for_dependency(*) = [specs, errors]
  end

  FakeError = Struct.new(:error)

  setup do
    @spec = Gem::Specification.new('example', '1.0.0')
    @source = Gem::Source.new('https://rubygems.org/')
  end

  test 'returns the source of a released version' do
    with_fetcher specs: [[@spec, @source]] do
      assert_equal 'https://rubygems.org/', ReleaseSource.new(@spec).uri.to_s
    end
  end

  test 'returns nothing for an unreleased version' do
    with_fetcher do
      assert_nil ReleaseSource.new(@spec).uri
    end
  end

  test 'raises if the source cannot be checked' do
    with_fetcher errors: [FakeError.new(Gem::RemoteFetcher::FetchError.new('offline', @source.uri))] do
      assert_raises(Gem::RemoteFetcher::FetchError) { ReleaseSource.new(@spec).uri }
    end
  end

  private

  def with_fetcher(specs: [], errors: [], &)
    Gem::SpecFetcher.stub(:fetcher, FakeFetcher.new(specs, errors), &)
  end
end
