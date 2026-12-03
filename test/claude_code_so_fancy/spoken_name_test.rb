# frozen_string_literal: true

require_relative "../test_helper"

module ClaudeCodeSoFancy
  # SpokenName turns a session's name into words that a speech engine reads well.
  class SpokenNameTest < Minitest::Test
    def spoken(name) = SpokenName.new(name).to_s

    def test_turns_a_slash_into_a_space
      assert_equal "setdef runbook", spoken("setdef/runbook")
    end

    def test_turns_an_underscore_into_a_space
      assert_equal "claude code so fancy", spoken("claude_code_so_fancy")
    end

    def test_turns_a_hyphen_into_a_space
      assert_equal "claude code so fancy", spoken("claude-code-so-fancy")
    end

    def test_turns_the_separator_before_a_color_into_one_space
      assert_equal "setdef runbook green", spoken("setdef/runbook · green")
    end

    def test_splits_before_a_capital_that_follows_a_lowercase_letter
      assert_equal "Ratatui Ruby", spoken("RatatuiRuby")
    end

    def test_splits_before_every_capital_that_follows_a_lowercase_letter
      assert_equal "Ratatui Ruby Tools", spoken("RatatuiRubyTools")
    end

    def test_splits_every_capital_run_before_the_capital_that_starts_a_word
      assert_equal "HTTP Server API Key", spoken("HTTPServerAPIKey")
    end

    def test_splits_before_a_capital_that_follows_a_digit
      assert_equal "ruby3 Rails", spoken("ruby3Rails")
    end

    def test_splits_a_run_of_capitals_before_the_capital_that_starts_a_word
      assert_equal "HTTP Server", spoken("HTTPServer")
    end

    def test_keeps_an_acronym_whole
      assert_equal "HTTP", spoken("HTTP")
    end

    def test_keeps_a_plural_acronym_whole
      assert_equal "URLs", spoken("URLs")
    end

    def test_keeps_an_acronym_before_a_lowercase_word_whole
      assert_equal "HTTP server", spoken("HTTP server")
    end

    def test_splits_a_capital_run_before_a_word_of_two_lowercase_letters
      assert_equal "ID Foo", spoken("IDFoo")
    end

    def test_keeps_a_capital_run_before_one_lowercase_letter_whole
      assert_equal "IDs", spoken("IDs")
    end

    def test_squeezes_runs_of_spaces
      assert_equal "a b c", spoken("a  /  b__c")
    end

    def test_trims_spaces_from_both_ends
      assert_equal "a", spoken("/a/")
    end

    def test_speaks_an_empty_name_as_nothing
      assert_equal "", spoken("")
    end
  end
end
