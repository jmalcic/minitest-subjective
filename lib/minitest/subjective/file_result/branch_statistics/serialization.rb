# frozen_string_literal: true

module Minitest
  module Subjective
    class FileResult
      class BranchStatistics
        module Serialization # :nodoc:
          def to_json(*args)
            branches.to_h { |conditional| [conditional.key_array.to_json, conditional] }
                    .to_json(*args)
          end
        end
      end
    end
  end
end
