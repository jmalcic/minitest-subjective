# frozen_string_literal: true

module Minitest
  module Subjective
    class Railtie < ::Rails::Railtie # :nodoc:
      initializer 'minitest_subjective.start_coverage', before: :setup_main_autoloader do
        Subjective.start_coverage
      end
    end
  end
end
