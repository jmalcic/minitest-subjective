# frozen_string_literal: true

require_relative 'release_source'

desc 'Prints the source the current version was released to, if it has been released'
task :release_source do
  puts ReleaseSource.new(Gem::Specification.load('minitest-subjective.gemspec')).uri
end
