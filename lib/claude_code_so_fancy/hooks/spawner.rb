# frozen_string_literal: true

module ClaudeCodeSoFancy
  module Hooks
    class Spawner
      QUIET = { in: File::NULL, out: File::NULL, err: File::NULL }.freeze

      def detached(command) = Process.detach(spawn(*command, **QUIET))
    end
  end
end
