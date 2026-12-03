# frozen_string_literal: true

require_relative "../test_helper"
require "fileutils"
require "tmpdir"

module ClaudeCodeSoFancy
  # Terminal writes to a device file, here in a temporary folder that stands in for /dev.
  class TerminalTest < Minitest::Test
    def setup
      @dir = Pathname(Dir.mktmpdir)
    end

    def teardown
      FileUtils.remove_entry(@dir)
    end

    def test_writes_the_text_to_the_ttys_device
      @dir.join("ttys001").write("")

      Terminal.new(@dir).write("ttys001", "hello")

      assert_equal "hello", @dir.join("ttys001").read
    end

    def test_writes_to_a_device_in_a_subfolder
      @dir.join("pts").mkpath
      @dir.join("pts", "10").write("")

      Terminal.new(@dir).write("pts/10", "hi")

      assert_equal "hi", @dir.join("pts", "10").read
    end

    def test_writes_to_a_device_numbered_past_nine
      @dir.join("pts").mkpath
      @dir.join("pts", "12").write("")

      Terminal.new(@dir).write("pts/12", "x")

      assert_equal "x", @dir.join("pts", "12").read
    end

    def test_adds_to_what_the_device_already_holds
      @dir.join("ttys001").write("a")

      Terminal.new(@dir).write("ttys001", "b")

      assert_equal "ab", @dir.join("ttys001").read
    end

    def test_refuses_a_name_with_a_line_break_before_or_after_a_real_one
      @dir.join("ttys001").write("")

      assert_raises(ArgumentError) { Terminal.new(@dir).write("ttys001\nx", "x") }
      assert_raises(ArgumentError) { Terminal.new(@dir).write("x\nttys001", "x") }
      assert_equal "", @dir.join("ttys001").read
    end

    def test_refuses_a_subfolder_that_is_not_numbered
      assert_raises(ArgumentError) { Terminal.new(@dir).write("pts/a", "x") }
      assert_raises(ArgumentError) { Terminal.new(@dir).write("a/b/1", "x") }
    end

    def test_never_creates_a_device_that_does_not_exist
      assert_raises(Errno::ENOENT) { Terminal.new(@dir).write("ttys001", "x") }
      refute @dir.join("ttys001").exist?
    end

    def test_refuses_a_name_that_would_leave_the_device_folder
      outside = @dir.join("outside")
      outside.write("")
      devices = @dir.join("dev")
      devices.mkpath

      error = assert_raises(ArgumentError) { Terminal.new(devices).write("../outside", "x") }
      assert_equal "not a terminal name", error.message
      assert_raises(ArgumentError) { Terminal.new(devices).write("dev/..", "x") }
      assert_equal "", outside.read
    end

    def test_refuses_an_absolute_name_and_an_empty_one
      assert_raises(ArgumentError) { Terminal.new(@dir).write("/etc/passwd", "x") }
      assert_raises(ArgumentError) { Terminal.new(@dir).write("", "x") }
    end

    def test_writes_to_dev_by_default
      assert_equal Pathname("/dev"), Terminal.new.devices
    end
  end
end
