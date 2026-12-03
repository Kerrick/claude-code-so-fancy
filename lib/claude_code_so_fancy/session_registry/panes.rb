# frozen_string_literal: true

require "json"
require_relative "entry"

module ClaudeCodeSoFancy
  class SessionRegistry
    # The panes the registry knows at one moment, held in memory.
    class Panes
      def self.entries_in(text)
        stored = JSON.parse(text)
        return {} unless stored.is_a?(Hash)

        stored.filter_map { |pane, raw| (entry = Entry.parse(raw)) && [pane, entry] }.to_h
      rescue JSON::ParserError
        {}
      end

      def initialize(entries, colors:, processes:, now:)
        @colors = colors
        @processes = processes
        @now = now
        @entries = entries.select { |pane, entry| processes.claude_in?(pane) || now - entry.seen < GRACE }
      end

      def claim(pane, place, preferred)
        current = @entries.fetch(pane) do
          Entry.new(color: @colors.choose(preferred, @entries.values.map(&:color)), place:, title: nil, tint: nil, seen: @now)
        end
        @entries[pane] = current.with(place:, seen: @now)
      end

      def entry(pane) = @entries[pane]

      def name(pane)
        entry = @entries.fetch(pane) { return }
        place = entry.place
        shared?(pane, place) ? "#{place} · #{@colors.name(entry.color)}" : place
      end

      def remember_title(pane, title)
        entry = @entries.fetch(pane) { return }
        @entries[pane] = entry.with(title:)
        nil
      end

      def own_title?(pane, title)
        entry = @entries.fetch(pane) { return false }
        title.nil? || entry.called?(title) || @colors.named_in?(title)
      end

      def retint(pane, hex)
        entry = @entries.fetch(pane) { return false }
        return false if entry.tint == hex

        @entries[pane] = entry.with(tint: hex)
        true
      end

      def stored = @entries.transform_values(&:stored)

      private def shared?(pane, place)
        @entries.any? do |other_pane, other|
          other_pane != pane && other.place == place && @processes.claude_in?(other_pane)
        end
      end
    end
  end
end
