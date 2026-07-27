# frozen_string_literal: true

module Minitest
  module Subjective
    class FileResult
      class LineStatistics
        module Serialization # :nodoc:
          def serialize(path)
            lines.each_with_object(Array.new(File.foreach(path).count.next)) do |(line_number, line_hits), arr|
              arr[line_number] = line_hits.hits
            end
          end
        end
      end
    end
  end
end
