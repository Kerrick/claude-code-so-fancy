# frozen_string_literal: true

module ClaudeCodeSoFancy
  class SessionRegistry
    # A text file that one process at a time reads and rewrites.
    class Store
      def initialize(path)
        @path = path
      end

      def edit
        File.open(@path, File::RDWR | File::CREAT, 0o600) do |file|
          file.flock(File::LOCK_EX)
          result, text = yield(file.read)
          replace(file, text)
          result
        end
      end

      private def replace(file, text)
        file.rewind
        file.truncate(0)
        file.write(text)
      end
    end
  end
end
