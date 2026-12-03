# frozen_string_literal: true

require "fileutils"
require "stringio"
require "tmpdir"
require_relative "../../test_helper"

module ClaudeCodeSoFancy
  module Hooks
    # Context.build puts a hook's surroundings together from a World, in temporary folders.
    class ContextTest < Minitest::Test
      NOW = Time.new(2026, 12, 2, 12)

      def setup
        @dir = Pathname(Dir.mktmpdir)
        @folders = Folders.new(home: @dir, config: @dir.join("config"), state: @dir.join("state/nested"))
      end

      def teardown
        FileUtils.remove_entry(@dir)
      end

      def build(env: { "PATH" => "" }, table: ProcessListing.table(""))
        world = World.new(stdin: StringIO.new, stdout: StringIO.new, stderr: StringIO.new, env:, clock: -> { NOW },
          ppid: 77, program: "/bin/hook", folders: @folders, snapshot: -> { table },
          appearance: -> { Appearance.new(dark: false) }, terminal: Terminal.new(@dir))
        Context.build(world, Edges.new(origin: :origin, spawner: :spawner, terminal: :terminal))
      end

      def test_creates_the_state_folder_when_it_is_missing
        build

        assert_predicate @folders.state, :directory?
      end

      def test_reads_the_configuration_from_the_configuration_folder
        @folders.config.mkpath
        @folders.config_file.write("features:\n  titles: false\n")

        refute_predicate build.config.features, :titles
      end

      def test_looks_for_say_on_the_path_in_the_environment
        bin = @dir.join("bin")
        bin.mkpath
        bin.join("say").write("#!/bin/sh\n")
        bin.join("say").chmod(0o755)

        assert_equal [true, false], [build(env: { "PATH" => bin.to_s }).config.features.voice, build.config.features.voice]
      end

      def test_keeps_the_registry_in_the_state_folder
        build(table: ProcessListing.table("400 1 ttys001 claude\n")).registry.claim("ttys001", "app", 32)

        assert_includes JSON.parse(@folders.registry_file.read), "ttys001"
      end

      def test_gives_the_registry_the_palettes_colors_and_names
        built = build(table: ProcessListing.table("400 1 ttys001 claude\n401 1 ttys002 claude\n"))
        built.registry.claim("ttys001", "app", 32)
        built.registry.claim("ttys002", "app", 32)

        assert_equal "app · yellow", built.registry.name("ttys002")
      end

      def test_gives_the_registry_the_time
        built = build(table: ProcessListing.table("400 1 ttys001 claude\n"))

        assert_equal NOW.to_i, built.registry.claim("ttys001", "app", 32).seen
      end

      def test_takes_the_parent_the_time_and_the_processes_from_the_world
        table = ProcessListing.table("")
        built = build(table:)

        assert_equal [77, NOW, table], [built.parent, built.now, built.processes]
      end

      def test_takes_the_edges_that_touch_the_computer_from_the_edges
        built = build

        assert_equal %i[origin spawner terminal], [built.origin, built.spawner, built.terminal]
      end
    end
  end
end
