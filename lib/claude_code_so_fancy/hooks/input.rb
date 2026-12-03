# frozen_string_literal: true

require "json"

module ClaudeCodeSoFancy
  module Hooks
    class Input
      def self.parse(text)
        data = JSON.parse(text)
        new(data.is_a?(Hash) ? data : {})
      rescue JSON::ParserError
        new({})
      end

      def initialize(data)
        @data = data
      end

      def event = text("hook_event_name")

      def cwd = text("cwd")

      def session_title = text("session_title")

      def notification_type = text("notification_type")

      private def text(key)
        value = @data[key]
        value if value.is_a?(String)
      end
    end
  end
end
