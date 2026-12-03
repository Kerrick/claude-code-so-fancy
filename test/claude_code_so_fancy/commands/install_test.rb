# frozen_string_literal: true

require_relative "../../test_helper"
require "claude_code_so_fancy/installer"
require "claude_code_so_fancy/settings_file"
require "json"
require "stringio"
require "tmpdir"

module ClaudeCodeSoFancy
  module Commands
    # Install adds the status line and the hooks to Claude Code's settings.
    class InstallTest < Minitest::Test
      EXE = "/gems/bin/claude_code_so_fancy"
      PATH = Pathname("/home/me/.claude/settings.json")
      CHANGED = %w[statusLine hooks.SessionStart hooks.UserPromptSubmit hooks.SessionEnd hooks.Notification].freeze
      USAGE = <<~USAGE.chomp
        Usage: claude_code_so_fancy install [options]
                --dry-run                    Say what would change, and write nothing
                --replace-status-line        Replace a status line that isn't this gem's
            -h, --help                       Print this message
      USAGE

      Fake = Struct.new(:stdout, :stderr, :program, :env, :folders)

      # A settings file in memory: what #read gives, and what #write was given.
      class FakeFile
        attr_reader :path, :written

        def initialize(content: nil, read_error: nil, write_error: nil)
          @path = PATH
          @content = content
          @read_error = read_error
          @write_error = write_error
          @written = []
        end

        def read
          raise @read_error if @read_error

          @content
        end

        def write(settings)
          raise @write_error if @write_error

          @written << settings
        end
      end

      def setup
        @stdout = StringIO.new
        @stderr = StringIO.new
      end

      def world(env: {}, home: Pathname("/home/me"))
        folders = Folders.new(home:, config: home.join("config"), state: home.join("state"))
        Fake.new(@stdout, @stderr, EXE, env, folders)
      end

      # OptionParser's own --help prints and exits the process, which Minitest
      # lets through and which ends the run of whoever is testing. A command
      # that exits instead of returning its status fails here.
      def run_command(*arguments, file: FakeFile.new)
        @file = file
        Install.new(world, file:).call(arguments)
      rescue SystemExit => exit
        flunk "install exited the process with status #{exit.status}; it returns its status"
      end

      def installed
        Installer.new(executable: EXE, replace_status_line: false).call(nil).settings
      end

      def test_installs_into_a_settings_file_that_is_absent
        status = run_command

        assert_equal [0, installed, "#{CHANGED.map { |name| "#{name}: added" }.join("\n")}\n", ""],
          [status, @file.written.first, @stdout.string, @stderr.string]
      end

      def test_writes_once
        run_command

        assert_equal 1, @file.written.length
      end

      def test_says_there_is_nothing_to_change_and_writes_nothing
        status = run_command(file: FakeFile.new(content: installed))

        assert_equal [0, "Nothing to change.\n", []], [status, @stdout.string, @file.written]
      end

      def test_says_what_it_would_change_and_writes_nothing_with_dry_run
        status = run_command("--dry-run")

        assert_equal [0, 5, []], [status, @stdout.string.lines.length, @file.written]
      end

      def test_says_there_is_nothing_to_change_with_dry_run
        run_command("--dry-run", file: FakeFile.new(content: installed))

        assert_equal "Nothing to change.\n", @stdout.string
      end

      def test_leaves_a_status_line_that_is_not_the_gems_and_exits_with_1
        other = { "statusLine" => { "type" => "command", "command" => "mine" } }
        status = run_command(file: FakeFile.new(content: other))
        message = "#{PATH}: statusLine is already set to `mine`. Run again with --replace-status-line to replace it."

        assert_equal [1, "", [], "#{message}\nNothing was changed.\n"],
          [status, @stdout.string, @file.written, @stderr.string]
      end

      def test_replaces_a_status_line_that_is_not_the_gems_when_told_to
        other = { "statusLine" => { "type" => "command", "command" => "mine" } }
        status = run_command("--replace-status-line", file: FakeFile.new(content: other))

        assert_equal [0, "statusLine: replaced", installed],
          [status, @stdout.string.lines.first.chomp, @file.written.first]
      end

      def test_says_what_is_wrong_with_a_file_it_cannot_read_and_exits_with_1
        error = SettingsFile::Unreadable.new("#{PATH} isn't valid JSON: oops")
        status = run_command(file: FakeFile.new(read_error: error))

        assert_equal [1, "", [], "#{PATH} isn't valid JSON: oops\nNothing was changed.\n"],
          [status, @stdout.string, @file.written, @stderr.string]
      end

      def test_says_what_is_wrong_when_it_cannot_write_and_exits_with_1
        status = run_command(file: FakeFile.new(write_error: Errno::EACCES.new))

        assert_equal [1, "", "#{PATH} could not be written: #{Errno::EACCES.new.message}\nNothing was changed.\n"],
          [status, @stdout.string, @stderr.string]
      end

      def test_refuses_an_option_it_does_not_have
        status = run_command("--nope")

        assert_equal [2, "", [], "claude_code_so_fancy install: invalid option: --nope\n#{USAGE}\n"],
          [status, @stdout.string, @file.written, @stderr.string]
      end

      def test_refuses_an_argument_that_is_not_an_option
        status = run_command("extra", "more")

        assert_equal [2, "claude_code_so_fancy install: unexpected argument: extra\n#{USAGE}\n"],
          [status, @stderr.string]
      end

      def test_prints_its_usage_for_help
        %w[--help -h].each do |flag|
          setup
          status = run_command(flag)

          assert_equal [0, "#{USAGE}\n", "", []], [status, @stdout.string, @stderr.string, @file.written], flag
        end
      end

      def test_edits_the_settings_file_in_the_folder_that_claude_config_dir_names
        Dir.mktmpdir("install-test") do |folder|
          status = Install.new(world(env: { "CLAUDE_CONFIG_DIR" => folder })).call([])
          written = JSON.parse(File.read(File.join(folder, "settings.json")))

          assert_equal [0, "#{EXE} statusline"], [status, written["statusLine"]["command"]]
        end
      end

      def test_edits_the_settings_file_in_the_claude_folder_of_the_home_folder
        Dir.mktmpdir("install-test") do |folder|
          Install.new(world(home: Pathname(folder))).call([])

          assert File.file?(File.join(folder, ".claude", "settings.json"))
        end
      end

      def test_registers_with_the_cli_as_install
        command = CLI::COMMANDS.fetch("install")

        Dir.mktmpdir("install-test") do |folder|
          status = command.build.call(world(env: { "CLAUDE_CONFIG_DIR" => folder })).call(["--dry-run"])

          assert_equal [0, "Add the status line and hooks to Claude Code's settings", 5],
            [status, command.summary, @stdout.string.lines.length]
        end
      end
    end
  end
end
