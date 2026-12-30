# frozen_string_literal: true

require 'minitest/subjective'
require 'minitest/subjective/project'

if Minitest::Subjective::Project.new.depends_on?('zeitwerk')
  require 'minitest/subjective/zeitwerk'
else
  Minitest::Subjective.start_coverage
end
