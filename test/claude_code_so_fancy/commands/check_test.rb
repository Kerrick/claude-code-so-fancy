# frozen_string_literal: true

require_relative "../../test_helper"
require "stringio"

module ClaudeCodeSoFancy
  module Commands
    # Check prints each problem with the configuration, and says so when there is none.
    class CheckTest < Minitest::Test
      Fake = Struct.new(:config, :stdout)
      Settings = Struct.new(:problems)

      def problem(message, key: "features.titles") = ConfigProblem.new(file: "/c/config.yml", key:, message:)

      def run_check(*problems)
        stdout = StringIO.new
        status = Check.new(Fake.new(Settings.new(problems), stdout)).call([])
        [status, stdout.string]
      end

      def test_says_so_and_succeeds_when_the_configuration_has_no_problem
        assert_equal [0, "The configuration has no problems.\n"], run_check
      end

      def test_prints_each_problem_on_its_own_line_and_fails
        status, output = run_check(problem("must be true or false"), problem("must be a mapping", key: "tint"))

        assert_equal 1, status
        assert_equal "/c/config.yml: features.titles: must be true or false\n/c/config.yml: tint: must be a mapping\n", output
      end

      def test_escapes_control_characters_in_a_problem
        assert_equal [1, "/c/config.yml: features.titles: a\\e[2Jb\\n\n"], run_check(problem("a\e[2Jb\n"))
      end
    end
  end
end
