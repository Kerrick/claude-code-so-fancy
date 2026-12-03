# frozen_string_literal: true

require_relative "handler"

module ClaudeCodeSoFancy
  module Hooks
    class SessionEnd < Handler
      RESET_BACKGROUND = "\e]111\a"

      def call
        tinted = @context.registry.ended(pane)
        tty = @context.processes.tty(@claude)
        @context.terminal.write(tty, RESET_BACKGROUND) if tinted && tty
        nil
      end
    end
  end
end
