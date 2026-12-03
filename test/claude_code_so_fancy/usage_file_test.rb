# frozen_string_literal: true

require_relative "../test_helper"
require "fileutils"
require "json"
require "tmpdir"

module ClaudeCodeSoFancy
  # UsageFile keeps the status line's figures where agents can read them.
  class UsageFileTest < Minitest::Test
    NOW = Time.new(2026, 12, 2, 17, 31, 9, "-06:00")

    def setup
      @dir = Pathname(Dir.mktmpdir)
      @path = @dir.join("usage.json")
    end

    def teardown
      FileUtils.remove_entry(@dir)
    end

    def session(data = {}) = Session.new(data)

    def full_session
      session("session_id" => "abc-123", "rate_limits" => {
"five_hour" => { "used_percentage" => 12.5 },
"seven_day" => { "used_percentage" => 40 },
},
        "context_window" => { "used_percentage" => 7 })
    end

    def test_writes_the_time_the_figures_and_the_session_as_one_line_of_json
      UsageFile.new(@path).write(full_session, NOW)

      assert_equal %({"time":"2026-12-02T17:31:09-0600","week":40,"five_hour":12.5,"context":7,"session":"abc-123"}\n),
        @path.read
    end

    def test_writes_null_for_what_claude_code_does_not_report
      UsageFile.new(@path).write(session, NOW)

      assert_equal({
"time" => "2026-12-02T17:31:09-0600",
"week" => nil,
"five_hour" => nil,
"context" => nil,
"session" => nil,
}, JSON.parse(@path.read))
    end

    def test_makes_the_folder_it_writes_in
      path = @dir.join("a", "b", "usage.json")

      UsageFile.new(path).write(session, NOW)

      assert path.file?
    end

    def test_replaces_the_file_in_one_step_so_a_reader_never_sees_half_of_it
      @path.write("old\n")
      reader = @path.open

      UsageFile.new(@path).write(session, NOW)

      assert_equal ["old\n", true], [reader.read, @path.read.start_with?("{")]
    ensure
      reader&.close
    end

    def test_leaves_no_temporary_file_beside_it
      UsageFile.new(@path).write(session, NOW)

      assert_equal ["usage.json"], @dir.children.map { |child| child.basename.to_s }
    end

    def test_raises_a_system_call_error_when_the_folder_cannot_be_made
      @dir.join("blocker").write("")

      assert_raises(SystemCallError) { UsageFile.new(@dir.join("blocker", "usage.json")).write(session, NOW) }
    end

    def test_raises_a_system_call_error_and_leaves_no_temporary_file_when_it_cannot_write
      @path.mkpath

      assert_raises(SystemCallError) { UsageFile.new(@path).write(session, NOW) }
      assert_equal ["usage.json"], @dir.children.map { |child| child.basename.to_s }
    end
  end
end
