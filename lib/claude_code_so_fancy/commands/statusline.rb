# frozen_string_literal: true

require "json"
require_relative "../palette"
require_relative "../process_table"
require_relative "../session"
require_relative "../session_registry"
require_relative "../status_line"
require_relative "../tint"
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
        session = Session.new(parse(@world.stdin.read.to_s))
        now = @world.now
        show(config, session, now)
        record_usage(config, session, now)
        0
      end

      # The status line and the tint each need the session's color, so the pane
      # is claimed when either is on, and only the status line prints.
      private def show(config, session, now)
        features = config.features
        return unless features.status_line || features.tint

        color = color(session, config, now)
        @world.stdout.puts(StatusLine.new(session, color, width, now, flagged: !config.problems.empty?)) if features.status_line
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
      private def color(session, config, now)
        place = session.place
        preferred = Palette.preferred(place)
        begin
          claim(place, preferred, config, now) || preferred
        rescue SystemCallError => error
          complain("could not record the session's color", error)
          preferred
        end
      end

      private def claim(place, preferred, config, now)
        processes = @world.processes
        claude = processes.claude_above(@world.ppid) or return
        folders = config.folders
        folders.state.mkpath
        registry = SessionRegistry.new(path: folders.registry_file.to_s, colors: Palette::COLORS,
          color_names: Palette::NAMES, processes:, now:)
        pane = processes.pane(claude)
        color = registry.claim(pane, place, preferred).color
        tint(config, registry, pane, processes.tty(claude), color)
        color
      end

      # Tints the pane's terminal when the tint is on and the pane has one,
      # and only when the tint has changed since the last time.
      private def tint(config, registry, pane, tty, color)
        return unless config.features.tint && tty

        hex = Tint.new(config.tint).hex(color, dark: @world.appearance.call.dark?)
        @world.terminal.write(tty, "\e]11;#{hex}\a") if registry.retint(pane, hex)
      rescue SystemCallError, Tint::ThemeError => error
        complain("could not tint the terminal", error)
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
