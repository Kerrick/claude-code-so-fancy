# frozen_string_literal: true

require "fileutils"
require "rbconfig"
require "tmpdir"
require_relative "../../test_helper"

module ClaudeCodeSoFancy
  module Hooks
    # Spawner starts real programs, so the tests start Ruby itself.
    class SpawnerTest < Minitest::Test
      def setup
        @dir = Dir.mktmpdir
      end

      def teardown
        FileUtils.remove_entry(@dir)
      end

      def ruby(code, *arguments) = [RbConfig.ruby, "-e", code, *arguments]

      def test_runs_the_program_with_its_arguments
        marker = File.join(@dir, "arguments")
        Spawner.new.detached(ruby("File.write(ARGV[0], ARGV[1..].join('|'))", marker, "-v", "two words")).join

        assert_equal "-v|two words", File.read(marker)
      end

      def test_passes_an_argument_that_looks_like_shell_syntax_through_untouched
        marker = File.join(@dir, "arguments")
        Spawner.new.detached(ruby("File.write(ARGV[0], ARGV[1])", marker, "$(touch #{@dir}/pwned); `x` | y")).join

        assert_equal "$(touch #{@dir}/pwned); `x` | y", File.read(marker)
        refute_path_exists File.join(@dir, "pwned")
      end

      def test_returns_before_the_program_ends
        flag = File.join(@dir, "go")
        waiter = Spawner.new.detached(ruby("sleep 0.01 until File.exist?(ARGV[0])", flag))

        assert_predicate waiter, :alive?
        FileUtils.touch(flag)
        waiter.join
      end

      def test_discards_the_programs_output
        stdout, stderr = capture_subprocess_io do
          Spawner.new.detached(ruby("puts 'said'; warn 'oops'")).join
        end

        assert_equal ["", ""], [stdout, stderr]
      end

      def test_gives_the_program_no_input
        marker = File.join(@dir, "input")
        Spawner.new.detached(ruby("File.write(ARGV[0], $stdin.read.inspect)", marker)).join

        assert_equal '""', File.read(marker)
      end
    end
  end
end
