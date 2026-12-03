# frozen_string_literal: true

module ClaudeCodeSoFancy
  class SessionRegistry
    # What the registry keeps about one pane.
    Entry = Data.define(:color, :place, :title, :tint, :seen)

    # Reading an entry from the file, and writing it there.
    class Entry
      def self.parse(raw)
        return unless raw.is_a?(Hash)

        color, place, seen, title, tint = raw.values_at("color", "place", "seen", "title", "tint")
        return unless color.is_a?(Integer) && place.is_a?(String) && seen.is_a?(Integer)

        new(color:, place:, seen:, title: (title if title.is_a?(String)), tint: (tint if tint.is_a?(String)))
      end

      def stored = to_h.compact

      def called?(candidate) = [title, place].include?(candidate)
    end
  end
end
