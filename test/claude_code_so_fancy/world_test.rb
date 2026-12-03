# frozen_string_literal: true

require_relative "../test_helper"
require "fileutils"
require "stringio"
require "tmpdir"

module ClaudeCodeSoFancy
  # World gathers what a command touches outside the program.
  class WorldTest < Minitest::Test
    NOW = Time.new(2026, 12, 2, 17, 31, 0, "+00:00")

    def setup
      @dir = Pathname(Dir.mktmpdir)
      @folders = Folders.new(home: @dir.join("home"), config: @dir.join("config"), state: @dir.join("state"))
    end

    def teardown
      FileUtils.remove_entry(@dir)
    end

    def world(env: {})
      World.new(stdin: StringIO.new, stdout: StringIO.new, stderr: StringIO.new, env:, clock: -> { NOW }, ppid: 42,
        program: "/gems/bin/claude_code_so_fancy", folders: @folders, snapshot: -> { ProcessListing.table("") },
        appearance: -> { Appearance.new(dark: false) }, terminal: Terminal.new(@dir))
    end

    def test_live_uses_the_process_streams_environment_and_parent
      world = World.live

      assert_same $stdin, world.stdin
      assert_same $stdout, world.stdout
      assert_same $stderr, world.stderr
      assert_equal ENV.to_h, world.env
      assert_equal Process.ppid, world.ppid
    end

    def test_live_names_the_program_by_its_absolute_path
      assert_equal File.expand_path($PROGRAM_NAME), World.live.program
    end

    def test_live_finds_the_folders_for_this_platform
      assert_equal Folders.discover, World.live.folders
    end

    def test_live_reads_the_clock_and_lists_the_processes_when_asked
      world = World.live

      assert_in_delta Time.now, world.now, 5
      assert_instance_of ProcessTable, world.processes
    end

    def test_live_asks_the_system_for_its_appearance_and_writes_to_the_terminals_in_dev
      world = World.live

      assert_instance_of Appearance, world.appearance.call
      assert_equal Pathname("/dev"), world.terminal.devices
    end

    def test_now_reads_the_clock_each_time_it_is_asked
      times = [NOW, NOW + 1].each
      world = World.new(**world().to_h, clock: -> { times.next })

      assert_equal [NOW, NOW + 1], [world.now, world.now]
    end

    def test_processes_takes_a_snapshot
      table = ProcessListing.table("")
      world = World.new(**world().to_h, snapshot: -> { table })

      assert_same table, world.processes
    end

    def test_config_is_the_defaults_when_the_file_is_missing
      config = world.config

      assert_equal [@folders, true], [config.folders, config.features.status_line]
      assert_equal ["features.voice"], config.problems.map(&:key)
    end

    def test_config_reads_the_file_in_the_config_folder
      @folders.config.mkpath
      @folders.config_file.write("features:\n  status_line: false\n")

      assert_equal false, world.config.features.status_line
    end

    def test_config_looks_for_programs_on_the_path_in_the_environment
      bin = @dir.join("bin")
      bin.mkpath
      bin.join("say").write("")
      bin.join("say").chmod(0o755)

      assert_equal [true, false], [world(env: { "PATH" => bin.to_s }).config.features.voice, world.config.features.voice]
    end
  end
end
