# frozen_string_literal: true

require "fileutils"
require "minitest"
require "tmpdir"

# A throwaway home for the whole test process. Requiring this file, before any
# library code, points every variable that names a folder into a temporary
# folder, so a bug or a mutant that writes to the home folder, the settings
# file, or the configuration or state folders writes there, never to the real
# ones. It also moves the process into the temporary home, so a mutant that
# builds a relative path writes there and not into the project. A test that
# needs folders of its own sets its own variables.
module TestHome
  PREFIX = "claude-code-so-fancy-test-home"

  # Etcetera reads the XDG variables on Linux and macOS, and the first three
  # on Windows.
  FOLDERS = {
    "HOME" => "home",
    "USERPROFILE" => "home",
    "APPDATA" => "appdata",
    "LOCALAPPDATA" => "localappdata",
    "XDG_CONFIG_HOME" => "config",
    "XDG_DATA_HOME" => "data",
    "XDG_STATE_HOME" => "state",
    "XDG_CACHE_HOME" => "cache",
    "CLAUDE_CONFIG_DIR" => "claude",
  }.freeze
  VARIABLES = FOLDERS.keys.freeze

  class << self
    attr_reader :root, :environment, :project

    # The variables for a process that a test starts, such as the executable:
    # built from the temporary home, never from what the test process
    # inherited.
    def child_environment(overrides = {}) = environment.merge(overrides)

    def discard
      Dir.chdir(project)
      FileUtils.remove_entry(root, true)
    end

    # Deletes the homes that earlier processes left behind. Stryker (for Ruby)
    # ends the processes that load the tests with exit!, which skips the
    # cleanup at the end of a run, so each run clears what the one before it
    # left. A home whose process is still running stays.
    def sweep(parent = Dir.tmpdir)
      Dir.children(parent).each do |name|
        pid = name[/\A#{PREFIX}-(\d+)-/, 1]
        FileUtils.remove_entry(File.join(parent, name), true) if pid && !running?(Integer(pid))
      end
    end

    private def running?(pid)
      Process.kill(0, pid)
      true
    rescue Errno::ESRCH
      false
    rescue Errno::EPERM
      true
    end
  end

  sweep
  # The real path, so that a comparison holds where the temporary folder is a
  # link, as it is on macOS.
  @root = File.realpath(Dir.mktmpdir("#{PREFIX}-#{Process.pid}-"))
  @environment = FOLDERS.transform_values { |name| File.join(@root, name) }.freeze
  @environment.each_value { |folder| FileUtils.mkdir_p(folder) }
  ENV.update(@environment)
  @project = Dir.pwd
  # Relative entries, such as the "." that Rake's test task adds, would
  # otherwise name the temporary home from here on.
  $LOAD_PATH.map! { |folder| File.expand_path(folder) }
  Dir.chdir(@environment.fetch("HOME"))
  Minitest.after_run { discard }
end
