# frozen_string_literal: true

require_relative "../test_helper"

# Tests ClaudeCodeSoFancy::PlainText.
class PlainTextTest < Minitest::Test
  def test_leaves_ordinary_text_alone
    assert_equal "setdef/runbook · green", ClaudeCodeSoFancy::PlainText.of("setdef/runbook · green")
  end

  def test_removes_the_escape_that_starts_a_terminal_command
    assert_equal "a]0;titleb", ClaudeCodeSoFancy::PlainText.of("a\e]0;title\ab")
  end

  def test_removes_the_whole_c0_range_and_delete
    assert_equal "ab", ClaudeCodeSoFancy::PlainText.of("\u0000a\u001f\u007fb")
  end

  def test_removes_the_c1_range
    assert_equal "ab", ClaudeCodeSoFancy::PlainText.of("\u0080a\u009fb")
  end

  def test_keeps_the_characters_next_to_the_ranges
    assert_equal " ~ ", ClaudeCodeSoFancy::PlainText.of(" ~ ")
  end

  def test_removes_newlines_and_tabs
    assert_equal "ab", ClaudeCodeSoFancy::PlainText.of("a\n\tb")
  end
end
