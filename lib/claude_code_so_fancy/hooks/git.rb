# frozen_string_literal: true

module ClaudeCodeSoFancy
  module Hooks
    class Git
      def initialize(program: "git")
        @program = program
      end

      def origin_url(directory)
        command = [@program, "-C", directory, "remote", "get-url", "origin"]
        IO.popen(command, err: File::NULL, in: File::NULL, &:read).to_s.strip
      rescue SystemCallError
        ""
      end
    end
  end
end
