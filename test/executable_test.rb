# frozen_string_literal: true

require_relative "test_helper"
require "fileutils"
require "json"
require "open3"
require "rbconfig"
require "tmpdir"

# Runs the real executable, in a process of its own, against folders that
# the test makes. Everything else is tested without a process.
class ExecutableTest < Minitest::Test
  ROOT = File.expand_path("..", __dir__)
  VISIBLE = /\e\[[\d;]*m|\e\]8;;[^\a]*\a/

  def setup
    @home = Dir.mktmpdir
  end

  def teardown
    FileUtils.remove_entry(@home)
  end

  # Runs the executable with the folders etcetera finds all inside +@home+,
  # whatever the platform.
  def run_exe(*, input: "", columns: "60")
    env = {
"HOME" => @home,
"USERPROFILE" => @home,
"APPDATA" => @home,
"LOCALAPPDATA" => @home,
"XDG_CONFIG_HOME" => File.join(@home, "config"),
"XDG_STATE_HOME" => File.join(@home, "state"),
"XDG_DATA_HOME" => File.join(@home, "data"),
"COLUMNS" => columns,
}
    Open3.capture3(TestHome.child_environment(env), RbConfig.ruby, "-I", File.join(ROOT, "lib"), File.join(ROOT, "exe", "claude_code_so_fancy"),
      *, stdin_data: input)
  end

  def test_statusline_prints_the_line_for_claude_codes_json_and_writes_the_usage_file
    usage = File.join(@home, "usage.json")
    config = File.join(@home, "config", "claude-code-so-fancy")
    FileUtils.mkdir_p(config)
    File.write(File.join(config, "config.yml"), "features:\n  usage_file: true\nusage_file:\n  path: #{usage}\n")
    input = JSON.generate("workspace" => { "current_dir" => "/work/app" }, "model" => { "display_name" => "opus" },
      "context_window" => { "used_percentage" => 7 }, "session_id" => "abc")

    out, err, status = run_exe("statusline", input:)

    assert_equal ["", 0], [err, status.exitstatus]
    assert_match(/\A \d{1,2}:\d\d[ap]m  app {2,}week \?%  context 7%▁  O \n\z/, out.gsub(VISIBLE, ""))
    assert_equal 57, out.gsub(VISIBLE, "").length
    assert_equal ["abc", 7, nil], JSON.parse(File.read(usage)).values_at("session", "context", "week")
  end
end
