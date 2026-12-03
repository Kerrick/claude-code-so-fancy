# frozen_string_literal: true

require_relative "test_helper"
require "json"
require "open3"
require "rbconfig"
require "tmpdir"

# Runs the real executable's install command against a temporary settings
# folder.
class InstallEndToEndTest < Minitest::Test
  EXE = File.expand_path("../exe/claude_code_so_fancy", __dir__)
  LIB = File.expand_path("../lib", __dir__)

  def install(folder, *)
    Open3.capture3(TestHome.child_environment("CLAUDE_CONFIG_DIR" => folder), RbConfig.ruby, "-I", LIB, EXE, "install", *)
  end

  def test_installs_beside_what_is_there_and_then_changes_nothing
    Dir.mktmpdir("install-end-to-end-test") do |folder|
      settings = File.join(folder, "settings.json")
      File.write(settings, JSON.generate({ "theme" => "dark", "hooks" => { "Stop" => [] } }))

      first = install(folder)
      written = JSON.parse(File.read(settings))
      second = install(folder)

      session_end = written["hooks"]["SessionEnd"][0]["hooks"][0]["command"]

      assert_equal [0, 5, ""], [first.last.exitstatus, first[0].lines.length, first[1]]
      assert_equal ["dark", "#{EXE} statusline", "#{EXE} hook"],
        [written["theme"], written["statusLine"]["command"], session_end]
      assert_equal [0, "Nothing to change.\n", ""], [second.last.exitstatus, second[0], second[1]]
    end
  end
end
