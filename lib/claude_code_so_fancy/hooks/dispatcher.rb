# frozen_string_literal: true

require_relative "session_end"
require_relative "spoken_alert"
require_relative "titles"

module ClaudeCodeSoFancy
  module Hooks
    class Dispatcher
      HANDLERS = {
        "SessionStart" => Titles,
        "UserPromptSubmit" => Titles,
        "Notification" => SpokenAlert,
        "SessionEnd" => SessionEnd,
      }.freeze

      def self.handles?(input) = HANDLERS.key?(input.event)

      def initialize(context)
        @context = context
      end

      def call(input)
        handler = HANDLERS[input.event] or return
        claude = @context.processes.claude_above(@context.parent) or return
        handler.new(@context, input, claude).call
      end
    end
  end
end
