# frozen_string_literal: true

require_relative "../../test_helper"

module ClaudeCodeSoFancy
  module Hooks
    # Input reads the JSON that Claude Code sends a hook on standard input.
    class InputTest < Minitest::Test
      def test_reads_the_fields_a_hook_uses
        json = '{"hook_event_name":"Notification","cwd":"/work/app","session_title":"app","notification_type":"idle_prompt"}'
        input = Input.parse(json)

        assert_equal %w[Notification /work/app app idle_prompt],
          [input.event, input.cwd, input.session_title, input.notification_type]
      end

      def test_reads_a_missing_field_as_nil
        input = Input.parse("{}")

        assert_equal [nil, nil, nil, nil], [input.event, input.cwd, input.session_title, input.notification_type]
      end

      def test_reads_a_field_of_the_wrong_type_as_nil
        input = Input.parse('{"hook_event_name":1,"cwd":[],"session_title":{},"notification_type":true}')

        assert_equal [nil, nil, nil, nil], [input.event, input.cwd, input.session_title, input.notification_type]
      end

      def test_reads_text_that_is_not_json_as_having_no_fields
        assert_nil Input.parse("not json").event
      end

      def test_reads_json_that_is_not_an_object_as_having_no_fields
        assert_nil Input.parse('["SessionStart"]').event
      end

      def test_reads_empty_text_as_having_no_fields
        assert_nil Input.parse("").event
      end
    end
  end
end
