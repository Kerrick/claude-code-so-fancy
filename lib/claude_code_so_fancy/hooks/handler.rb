# frozen_string_literal: true

module ClaudeCodeSoFancy
  module Hooks
    class Handler
      def initialize(context, input, claude)
        @context = context
        @input = input
        @claude = claude
      end

      private def pane = @context.processes.pane(@claude)
    end
  end
end
