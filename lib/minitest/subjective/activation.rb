# frozen_string_literal: true

module Minitest
  module Subjective
    module Activation # :nodoc: all
      module ClassMethods
        attr_accessor :enabled

        def enable!
          self.enabled = true
        end

        def enabled?
          enabled || enabled_by_env? || ARGV.include?('--subjective')
        end

        private

        def enabled_by_env?
          !['', '0', 'false'].include?(ENV.fetch('MINITEST_SUBJECTIVE', '').downcase)
        end
      end

      def self.included(base)
        base.extend(ClassMethods)
      end
    end
  end
end
