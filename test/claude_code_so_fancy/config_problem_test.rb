# frozen_string_literal: true

require_relative "../test_helper"

module ClaudeCodeSoFancy
  # ConfigProblem reads as one line for a person, and as one that is safe to print.
  class ConfigProblemTest < Minitest::Test
    def problem(message, key: "tint.strength", file: "/c/config.yml")
      ConfigProblem.new(file:, key:, message:)
    end

    def test_escaped_is_to_s_when_nothing_needs_escaping
      assert_equal "/c/config.yml: tint.strength: must be a number", problem("must be a number").escaped
    end

    def test_escaped_writes_control_characters_as_escape_sequences
      assert_equal '/c/config.yml: tint.strength: a\e]0;x\ab\nc\x7F\u0085', problem("a\e]0;x\ab\nc\u007f\u0085").escaped
    end

    def test_escaped_escapes_control_characters_in_the_file_and_key_too
      line = problem("bad", key: "a\eb", file: "/c\t/config.yml").escaped

      assert_equal '/c\t/config.yml: a\eb: bad', line
    end

    def test_escaped_leaves_other_text_alone
      assert_equal "/c/config.yml: tint.strength: café ✓", problem("café ✓").escaped
    end

    def test_escaped_replaces_bytes_that_are_not_text
      assert_equal "/c/config.yml: tint.strength: a�b", problem("a\xFFb").escaped
    end
  end
end
