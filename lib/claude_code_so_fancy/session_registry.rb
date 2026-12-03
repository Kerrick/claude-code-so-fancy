# frozen_string_literal: true

require "json"
require_relative "process_table"
require_relative "session_registry/colors"
require_relative "session_registry/panes"
require_relative "session_registry/store"

module ClaudeCodeSoFancy
  # The panes running Claude Code sessions, shared by all of them.
  class SessionRegistry
    GRACE = 600

    def initialize(path:, colors:, color_names:, processes:, now:)
      @store = Store.new(path)
      @now = now.to_i
      @panes_in = lambda do |text|
        Panes.new(Panes.entries_in(text), colors: Colors.new(colors, color_names), processes:, now: @now)
      end
    end

    def claim(pane, place, preferred) = update { |panes| panes.claim(pane, place, preferred) }

    def entry(pane) = update { |panes| panes.entry(pane) }

    def name(pane) = update { |panes| panes.name(pane) }

    def remember_title(pane, title) = update { |panes| panes.remember_title(pane, title) }

    def own_title?(pane, title) = update { |panes| panes.own_title?(pane, title) }

    def ended(pane) = update { |panes| panes.retint(pane, nil) }

    def retint(pane, hex) = update { |panes| panes.retint(pane, hex) }

    private def update
      @store.edit do |text|
        panes = @panes_in.call(text)
        [yield(panes), JSON.generate(panes.stored)]
      end
    end
  end
end
