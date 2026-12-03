# frozen_string_literal: true

require_relative "test_helper"

# Smoke test for the gem skeleton.
class ClaudeCodeSoFancyTest < Minitest::Test
  def test_version_is_defined
    refute_nil ClaudeCodeSoFancy::VERSION
  end
end
