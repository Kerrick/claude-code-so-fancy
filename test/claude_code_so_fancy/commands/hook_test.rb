# frozen_string_literal: true

require "fileutils"
require "json"
require "stringio"
require "tmpdir"
require_relative "../hooks/hooks_test_case"

module ClaudeCodeSoFancy
  module Commands
    # Hook is what runs when Claude Code runs the hook command: JSON in, JSON out, and status 0.
    class HookTest < Minitest::Test
      NOW = Time.new(2026, 12, 2, 12)

      Fake = Struct.new(:stdin, :stdout, :stderr, :ppid, :folders, :now, :config, :processes)

      def setup
        @dir = Pathname(Dir.mktmpdir)
        @folders = Folders.new(home: @dir, config: @dir.join("config"), state: @dir.join("state", "deep"))
        @stdout = StringIO.new
        @stderr = StringIO.new
        @edges = Hooks::Edges.new(origin: Hooks::HooksTestCase::FakeOrigin.new("/work/app" => "git@github.com:setdef/runbook.git"),
          spawner: Hooks::HooksTestCase::RecordingSpawner.new, terminal: Hooks::HooksTestCase::RecordingTerminal.new)
      end

      def teardown
        FileUtils.remove_entry(@dir)
      end

      # Claude Code runs in ttys001, and the hook, pid 101, is its child.
      def claude = ProcessTable.new("100 1 ttys001 claude\n101 100 ttys001 sh\n")

      def run_hook(text, folders: @folders, processes: claude, config: "")
        programs = Hooks::HooksTestCase::Programs.new(%w[say])
        world = Fake.new(StringIO.new(text), @stdout, @stderr, 101, folders, NOW,
          Config.parse(config, folders:, programs:), processes)
        Hook.new(world, @edges).call([])
      end

      def test_prints_the_title_for_a_session_that_starts
        status = run_hook('{"hook_event_name":"SessionStart","cwd":"/work/app"}')
        json = '{"hookSpecificOutput":{"hookEventName":"SessionStart","sessionTitle":"setdef/runbook"}}'

        assert_equal [0, "#{json}\n", ""], [status, @stdout.string, @stderr.string]
      end

      def test_keeps_the_sessions_in_the_registry_in_the_state_folder
        run_hook('{"hook_event_name":"SessionStart","cwd":"/work/app"}')

        assert_equal "setdef/runbook", JSON.parse(@folders.registry_file.read).dig("ttys001", "place")
      end

      def test_says_which_session_needs_you
        run_hook('{"hook_event_name":"SessionStart","cwd":"/work/app"}')
        run_hook('{"hook_event_name":"Notification","notification_type":"idle_prompt"}')

        assert_equal [["say", "Claude is done in setdef runbook."]], @edges.spawner.commands
      end

      def test_prints_nothing_when_there_is_nothing_to_say
        status = run_hook('{"hook_event_name":"Notification","notification_type":"auth_success"}')

        assert_equal [0, "", ""], [status, @stdout.string, @stderr.string]
      end

      def test_ends_with_status_0_for_input_that_is_not_json
        assert_equal [0, "", ""], [run_hook("not json"), @stdout.string, @stderr.string]
      end

      def test_does_not_look_at_the_processes_or_the_state_for_an_event_it_does_not_handle
        status = run_hook('{"hook_event_name":"PreToolUse"}', processes: nil)

        assert_equal [0, "", "", false], [status, @stdout.string, @stderr.string, @folders.state.exist?]
      end

      def test_ends_with_status_0_and_names_the_kind_of_error_on_stderr_when_the_hooks_work_fails
        @folders.state.dirname.mkpath
        @folders.state.write("a file where the folder should be")
        status = run_hook('{"hook_event_name":"SessionStart","cwd":"/work/app"}')

        assert_equal [0, "", "claude_code_so_fancy: hook failed: Errno::EEXIST\n"], [status, @stdout.string, @stderr.string]
      end

      def test_uses_the_real_edges_unless_given_others
        edges = Hook.new(Fake.new).edges

        assert_equal [Hooks::Git, Hooks::Spawner, Hooks::Terminal],
          [edges.origin.class, edges.spawner.class, edges.terminal.class]
      end
    end
  end
end
