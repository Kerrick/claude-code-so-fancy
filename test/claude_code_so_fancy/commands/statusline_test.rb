# frozen_string_literal: true

require_relative "../../test_helper"
require "fileutils"
require "json"
require "stringio"
require "tmpdir"

module ClaudeCodeSoFancy
  module Commands
    # Statusline reads Claude Code's JSON and prints the line, with the world passed in as fakes.
    class StatuslineTest < Minitest::Test
      NOW = Time.new(2026, 12, 2, 17, 31, 9, "-06:00")
      SESSION = {
"workspace" => { "current_dir" => "/work/app" },
"model" => { "display_name" => "opus" },
"session_id" => "abc",
"context_window" => { "used_percentage" => 7 },
}.freeze
      PLACE_COLOR = Palette.preferred("app")

      Programs = Struct.new(:unused) do
        def available?(_program) = true
      end

      Fake = Struct.new(:stdin, :stdout, :stderr, :env, :ppid, :folders, :now, :config, :processes)

      def setup
        @dir = Pathname(Dir.mktmpdir)
        @folders = Folders.new(home: @dir, config: @dir.join("config"), state: @dir.join("state", "deep"))
        @stdout = StringIO.new
        @stderr = StringIO.new
      end

      def teardown
        FileUtils.remove_entry(@dir)
      end

      # A process table in which Claude Code runs in ttys001, and the process
      # that runs the status line, pid 101, is its child.
      def claude_in(*ttys)
        ttys.each_with_index.map { |tty, index| "#{100 + (index * 10)} 1 #{tty} claude" }
          .push("101 100 ttys001 sh").join("\n").then { |listing| ProcessTable.new("#{listing}\n") }
      end

      def run_command(input = JSON.generate(SESSION), config: "", env: { "COLUMNS" => "80" }, processes: claude_in("ttys001"))
        settings = Config.parse(config, folders: @folders, programs: Programs.new)
        world = Fake.new(StringIO.new(input), @stdout, @stderr, env, 101, @folders, NOW, settings, processes)
        Statusline.new(world).call([])
      end

      def line(color: PLACE_COLOR, width: 76, session: SESSION, flagged: false)
        "#{StatusLine.new(Session.new(session), color, width, NOW, flagged:)}\n"
      end

      def registry = JSON.parse(@folders.state.join("sessions.json").read)

      def test_prints_the_line_in_the_places_color_and_succeeds
        assert_equal 0, run_command

        assert_equal line, @stdout.string
      end

      def test_claims_the_pane_that_claude_code_runs_in
        run_command

        assert_equal({ "ttys001" => { "color" => PLACE_COLOR, "place" => "app", "seen" => NOW.to_i } }, registry)
      end

      def test_makes_the_state_folder
        run_command

        assert @folders.state.directory?
      end

      def test_gives_a_second_pane_with_the_same_place_the_next_color
        run_command(processes: claude_in("ttys002", "ttys001"))
        run_command(processes: claude_in("ttys001", "ttys002"))

        assert_equal 2, registry.size
        refute_equal registry.fetch("ttys001").fetch("color"), registry.fetch("ttys002").fetch("color")
      end

      def test_keeps_the_color_a_pane_already_has
        run_command
        run_command

        assert_equal line * 2, @stdout.string
      end

      def test_uses_the_preferred_color_and_leaves_the_registry_alone_without_a_claude_process
        run_command(processes: ProcessTable.new("101 1 ttys001 sh\n"))

        assert_equal line, @stdout.string
        refute @folders.state.exist?
      end

      def test_takes_the_width_from_columns_less_four
        run_command(env: { "COLUMNS" => "100" })

        assert_equal line(width: 96), @stdout.string
      end

      def test_has_no_width_without_columns
        run_command(env: {})

        assert_equal line(width: 0), @stdout.string
      end

      def test_has_no_width_when_columns_is_not_a_number_or_is_below_five
        run_command(env: { "COLUMNS" => "wide" })
        run_command(env: { "COLUMNS" => "3" })

        assert_equal line(width: 0) * 2, @stdout.string
      end

      def test_treats_input_that_is_not_json_as_an_empty_object
        run_command("not json")

        assert_equal line(session: {}, color: Palette.preferred("/")), @stdout.string
      end

      def test_treats_json_that_is_not_an_object_as_an_empty_object
        run_command("[1]")
        run_command("7")

        assert_equal line(session: {}, color: Palette.preferred("/")) * 2, @stdout.string
      end

      def test_prints_nothing_when_the_status_line_is_off
        status = run_command(config: "features:\n  status_line: false\n", processes: nil)

        assert_equal [0, "", ""], [status, @stdout.string, @stderr.string]
        refute @folders.state.exist?
      end

      def test_flags_a_configuration_problem
        run_command(config: "features:\n  titles: 3\n")

        assert_equal line(flagged: true), @stdout.string
        refute_includes @stdout.string, "must be"
      end

      def test_writes_the_usage_file_when_that_feature_is_on
        path = @dir.join("out", "usage.json")
        run_command(config: "features:\n  usage_file: true\nusage_file:\n  path: #{path}\n")

        assert_equal %({"time":"2026-12-02T17:31:09-0600","week":null,"five_hour":null,"context":7,"session":"abc"}\n),
          path.read
      end

      def test_writes_the_usage_file_even_with_no_claude_process
        path = @dir.join("usage.json")
        run_command(config: "features:\n  usage_file: true\nusage_file:\n  path: #{path}\n",
          processes: ProcessTable.new(""))

        assert path.file?
      end

      def test_writes_no_usage_file_when_the_feature_is_on_but_no_path_is_set
        settings = Config.parse("", folders: @folders, programs: Programs.new)
          .then { |config| config.with(features: config.features.with(usage_file: true)) }
        world = Fake.new(StringIO.new("{}"), @stdout, @stderr, {}, 101, @folders, NOW, settings, claude_in("ttys001"))

        assert_equal 0, Statusline.new(world).call([])
        assert_empty @stderr.string
      end

      def test_writes_no_usage_file_when_that_feature_is_off
        path = @dir.join("usage.json")
        run_command(config: "usage_file:\n  path: #{path}\n")

        refute path.exist?
      end

      def test_prints_the_line_and_says_so_on_stderr_when_the_usage_file_cannot_be_written
        path = @dir.join("blocker")
        path.write("")
        status = run_command(config: "features:\n  usage_file: true\nusage_file:\n  path: #{path.join('usage.json')}\n")

        assert_equal [0, line], [status, @stdout.string]
        assert_match(/\Aclaude_code_so_fancy: could not write the usage file: Errno::\w+\n\z/, @stderr.string)
      end

      def test_prints_the_line_in_the_preferred_color_and_says_so_when_the_registry_cannot_be_used
        @folders.state.dirname.mkpath
        @folders.state.write("")
        status = run_command

        assert_equal [0, line], [status, @stdout.string]
        assert_match(/\Aclaude_code_so_fancy: could not record the session's color: Errno::\w+\n\z/, @stderr.string)
      end
    end
  end
end
