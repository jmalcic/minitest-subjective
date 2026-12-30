# frozen_string_literal: true

require 'rubygems/spec_fetcher'

# Finds where a version of a gem has been released.
class ReleaseSource
  def initialize(spec)
    @dependency = Gem::Dependency.new(spec.name, spec.version)
  end

  def uri
    released_specs.first&.last&.uri
  end

  private

  # Raise if RubyGems can't be checked, so that this isn't mistaken for the version being unreleased.
  def released_specs
    Gem::SpecFetcher.fetcher.spec_for_dependency(@dependency, false).then do |specs, errors|
      raise errors.first.error if errors.any?

      specs
    end
  end
end
