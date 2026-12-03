# frozen_string_literal: true

require "json"
require_relative "handler"

module ClaudeCodeSoFancy
  module Hooks
    class Titles < Handler
      def call
        return unless @context.config.features.titles

        claim
        retitle
      end

      private def claim
        directory = @input.cwd
        return unless @input.event == "SessionStart" && directory

        place = Session.in_directory(directory, @context.origin.origin_url(directory)).place
        @context.registry.claim(pane, place, Palette.preferred(place))
      end

      private def retitle
        current = @input.session_title
        name = @context.registry.name(pane) or return
        return unless @context.registry.own_title?(pane, current)

        title = PlainText.of(name)
        @context.registry.remember_title(pane, title)
        output(title) unless title == current
      end

      private def output(title)
        JSON.generate(hookSpecificOutput: { hookEventName: @input.event, sessionTitle: title })
      end
    end
  end
end
