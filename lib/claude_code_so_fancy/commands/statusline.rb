# frozen_string_literal: true

require "json"
require_relative "../palette"
require_relative "../process_table"
require_relative "../session"
require_relative "../session_registry"
require_relative "../status_line"
require_relative "../usage_file"

module ClaudeCodeSoFancy
  module Commands
    # Prints the status line that Claude Code shows for a session.
    class Statusline
      # Claude Code needs four of the terminal's columns for its own spacing,
      # and cuts off a wider line with an ellipsis.
      SPACING = 4

      def initialize(world)
        @world = world
      end

      def call(_arguments)
        config = @world.config
        return 0 unless config.features.status_line

        session = Session.new(parse(@world.stdin.read.to_s))
        now = @world.now
        color = color(session, config.folders.state, now)
        @world.stdout.puts(StatusLine.new(session, color, width, now, flagged: !config.problems.empty?))
        record_usage(config, session, now)
        0
      end

      # Claude Code's JSON, or nothing when it isn't JSON, which a Session
      # reads as an empty object.
      private def parse(text)
        JSON.parse(text)
      rescue JSON::ParserError
        nil
      end

      private def width = [@world.env["COLUMNS"].to_i - SPACING, 0].max

      # The color that the session's pane holds, or its place's preferred color
      # when no Claude Code process is found above this one, or when the
      # registry can't be used.
      private def color(session, state, now)
        place = session.place
        preferred = Palette.preferred(place)
        begin
          claim(place, preferred, state, now) || preferred
        rescue SystemCallError => error
          complain("could not record the session's color", error)
          preferred
        end
      end

      private def claim(place, preferred, state, now)
        processes = @world.processes
        claude = processes.claude_above(@world.ppid) or return
        state.mkpath
        registry = SessionRegistry.new(path: state.join("sessions.json").to_s, colors: Palette::COLORS,
          color_names: Palette::NAMES, processes:, now:)
        registry.claim(processes.pane(claude), place, preferred).color
      end

      private def record_usage(config, session, now)
        path = config.usage_file
        UsageFile.new(path).write(session, now) if path && config.features.usage_file
      rescue SystemCallError => error
        complain("could not write the usage file", error)
      end

      # Names the class of the error, never its message, which holds a path
      # that could carry control characters.
      private def complain(what, error)
        @world.stderr.puts("claude_code_so_fancy: #{what}: #{error.class}")
      end
    end
  end
end
