# frozen_string_literal: true

require "fileutils"
require "tmpdir"
require_relative "../../test_helper"

module ClaudeCodeSoFancy
  module Hooks
    # Terminal writes to files in a temporary folder that stands in for /dev.
    class TerminalTest < Minitest::Test
      def setup
        @dir = Pathname(Dir.mktmpdir)
      end

      def teardown
        FileUtils.remove_entry(@dir)
      end

      def terminal = Terminal.new(@dir)

      def test_writes_the_text_to_the_terminals_device
        FileUtils.touch(@dir.join("ttys001"))
        terminal.write("ttys001", "\e]111\a")

        assert_equal "\e]111\a", @dir.join("ttys001").read
      end

      def test_writes_to_a_device_in_a_subfolder
        FileUtils.mkdir(@dir.join("pts"))
        FileUtils.touch(@dir.join("pts/0"))
        terminal.write("pts/0", "x")

        assert_equal "x", @dir.join("pts/0").read
      end

      def test_writes_to_a_device_numbered_past_nine
        FileUtils.mkdir(@dir.join("pts"))
        FileUtils.touch(@dir.join("pts/12"))
        terminal.write("pts/12", "x")

        assert_equal "x", @dir.join("pts/12").read
      end

      def test_adds_to_what_the_device_already_holds
        @dir.join("ttys001").write("a")
        terminal.write("ttys001", "b")

        assert_equal "ab", @dir.join("ttys001").read
      end

      def test_does_not_create_a_device_that_is_missing
        assert_raises(Errno::ENOENT) { terminal.write("ttys404", "x") }
        refute_path_exists @dir.join("ttys404")
      end

      def test_writes_nothing_to_a_name_that_leaves_the_folder
        outside = @dir.join("outside")
        outside.mkpath
        FileUtils.touch(outside.join("target"))
        Terminal.new(outside).write("../outside/target", "x")

        assert_equal "", outside.join("target").read
      end

      def test_writes_nothing_to_a_name_with_a_trailing_line
        FileUtils.touch(@dir.join("ttys001"))
        terminal.write("ttys001\nx", "x")

        assert_equal "", @dir.join("ttys001").read
      end

      def test_writes_nothing_to_a_name_with_a_leading_line
        FileUtils.touch(@dir.join("ttys001"))
        terminal.write("x\nttys001", "x")

        assert_equal "", @dir.join("ttys001").read
      end

      def test_writes_nothing_to_an_empty_name
        terminal.write("", "x")

        assert_empty @dir.children
      end
    end
  end
end
