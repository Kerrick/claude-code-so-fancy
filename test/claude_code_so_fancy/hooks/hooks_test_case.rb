# frozen_string_literal: true

require "fileutils"
require "json"
require "tmpdir"
require_relative "../../test_helper"

module ClaudeCodeSoFancy
  module Hooks
    # A base for tests of hook handling: a context made of stand-ins, with a
    # real registry in a temporary folder and a made-up table of processes.
    class HooksTestCase < Minitest::Test
      # Origins by folder, for tests that need no git.
      class FakeOrigin
        def initialize(urls) = @urls = urls

        def origin_url(directory) = @urls.fetch(directory, "")
      end

      # Remembers the programs it was asked to start.
      class RecordingSpawner
        attr_reader :commands

        def initialize = @commands = []

        def detached(command)
          @commands << command
          Thread.new { nil }
        end
      end

      # Remembers what it was asked to write, and where.
      class RecordingTerminal
        attr_reader :writes

        def initialize = @writes = []

        def write(tty, text) = @writes << [tty, text]
      end

      # Lets the files that these tests say programs are on the PATH be found.
      Programs = Struct.new(:available) do
        def available?(program) = available.include?(program)
      end

      NOON = Time.new(2026, 12, 2, 12)
      COLORS = [32, 33, 35].freeze
      PARENT = 500

      def setup
        @dir = Dir.mktmpdir
        @origin = FakeOrigin.new({})
        @spawner = RecordingSpawner.new
        @terminal = RecordingTerminal.new
      end

      def teardown
        FileUtils.remove_entry(@dir)
      end

      def folders = Folders.new(home: Pathname("/home"), config: Pathname("/config"), state: Pathname(@dir))

      def config(yaml = "") = Config.parse(yaml, folders:, programs: Programs.new(%w[say]))

      # A table in which Claude Code (pid 400) runs under the hook (pid 500),
      # in a pane, then another Claude Code (pid 401) in another pane.
      def processes(*ttys)
        rows = ttys.each_with_index.map { |tty, index| "#{400 + index} 1 #{tty} claude" }
        rows << "#{PARENT} 400 #{ttys.first} sh"
        ProcessListing.table("#{rows.join("\n")}\n")
      end

      def registry_for(processes, now: NOON)
        SessionRegistry.new(path: File.join(@dir, "sessions.json"), colors: COLORS, color_names: Palette::NAMES,
          processes:, now:)
      end

      def build_context(yaml: "", ttys: %w[ttys001], now: NOON)
        table = processes(*ttys)
        Context.new(config: config(yaml), registry: registry_for(table, now:), processes: table, parent: PARENT,
          origin: @origin, spawner: @spawner, terminal: @terminal, now:)
      end

      def input(event, **fields) = Input.new({ "hook_event_name" => event }.merge(fields.transform_keys(&:to_s)))
    end
  end
end
