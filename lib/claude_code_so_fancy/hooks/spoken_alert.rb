# frozen_string_literal: true

require_relative "handler"

module ClaudeCodeSoFancy
  module Hooks
    class SpokenAlert < Handler
      WHAT_CLAUDE_DOES = {
        "idle_prompt" => "is done",
        "permission_prompt" => "needs you",
        "elicitation_dialog" => "needs you",
        "elicitation_url_dialog" => "needs you",
      }.freeze

      def call
        return unless @context.config.features.voice

        what = WHAT_CLAUDE_DOES[@input.notification_type] or return
        name = @context.registry.name(pane) or return
        entry = @context.registry.entry(pane) or return

        words = "Claude #{what} in #{SpokenName.new(PlainText.of(name))}."
        voice = @context.config.voice.voice_for(Palette::NAMES[entry.color], @context.now)
        @context.spawner.detached(["say", *(["-v", voice] if voice), words])
        nil
      end
    end
  end
end
