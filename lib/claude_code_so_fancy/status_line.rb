# frozen_string_literal: true

require "date"

module ClaudeCodeSoFancy
  class StatusLine
    EIGHTHS = [" ", "▁", "▂", "▃", "▄", "▅", "▆", "▇", "█"].freeze
    UNITS = { "h" => 3_600, "m" => 60 }.freeze
    CONTROL_CHARACTERS = /[\u0000-\u001f\u007f-\u009f]/
    INVISIBLE = /\e\[[\d;]*m|\e\]8;;[^\a]*\a/

    def initialize(session, color, width, now, flagged: false)
      @session = session
      @color = color
      @width = width
      @now = now
      @flagged = flagged
    end

    def to_s = "\e[7;#{@color}m#{text}\e[0m"

    # Where the line has room, the percentages sit at its right end.
    private def text
      left = " #{clock}  #{place}  "
      right = "#{percentages}#{model}#{flag} "
      gap = @width - visible_length(left) - visible_length(right)
      left + (" " * [gap, 0].max) + right
    end

    private def visible_length(text) = text.gsub(INVISIBLE, "").length

    private def clock = @now.strftime("%-I:%M%P")

    # The place's name links to its directory, so a terminal that follows
    # OSC 8 links can open it. Percent-encoding leaves nothing in the URL
    # that a terminal would read as a control sequence.
    private def place
      path = @session.directory.b.gsub(%r{[^\w/.~-]}n) { |byte| format("%%%02X", byte.ord) }
      "\e]8;;file://#{path}\a#{plain(@session.place)}\e]8;;\a"
    end

    # Text from outside the program may carry control characters, which a
    # terminal would read as commands.
    private def plain(text) = text.gsub(CONTROL_CHARACTERS, "")

    # A configuration problem shows as a mark only. Its text could be long, or
    # carry control characters, and `check` prints it.
    private def flag = (" ⚠" if @flagged)

    private def model
      initial = plain(@session.model_initial.to_s)
      " #{initial}" unless initial.empty?
    end

    # Some accounts have no 5-hour limit, so that one shows only when it's known.
    private def percentages
      five_hour = @session.five_hour && "5h #{percent(@session.five_hour, :five_hour)}"
      [
        five_hour,
        "week #{percent(@session.week, :week)}",
        "context #{percent(@session.context, :context)} #{cache}",
      ].compact.join("  ")
    end

    private def percent(value, window)
      return "?%" unless value

      "#{value}%#{gauge(value)}#{countdown(window)}"
    end

    # The time left before the prompt cache goes cold, and a gauge of how much
    # of its lifetime is spent, so a full gauge means act soon, as the others
    # do. Replying before it runs out reuses the cache.
    private def cache
      cache = @session.cache or return
      seconds = cache.expires ? seconds_until(cache.expires) : 0
      "#{duration(seconds)}#{gauge(100.0 - (100.0 * seconds / cache.lifetime))}"
    end

    # How long until an allowance starts over. Beyond tomorrow it counts
    # calendar days, so a Friday reset reads 3d all of Tuesday. Closer than
    # that, it counts whole hours, then minutes, then seconds, moving to the
    # next smaller unit once only one of the larger is left.
    private def countdown(window)
      reset = @session.resets[window] or return
      days = (reset.getlocal(@now.utc_offset).to_date - @now.to_date).to_i
      return " #{days}d" if days > 1

      " #{duration(seconds_until(reset))}"
    end

    private def seconds_until(time) = [time - @now, 0].max.floor

    private def duration(seconds)
      UNITS.each { |unit, size| return "#{seconds / size}#{unit}" if seconds / size > 1 }
      "#{seconds}s"
    end

    # A known share ends with a one-cell bar that rises in eighths, drawn
    # in the other shade of the line's own hue, so it reads as a graph on the
    # line. Reverse video is off inside the cell, so foreground and
    # background are set plainly there, and the line's settings come back
    # after it.
    private def gauge(value)
      bar = EIGHTHS[(value.clamp(0, 100) * 8 / 100.0).round]
      "\e[27;#{Palette.other_shade(@color)};#{@color + 10}m#{bar}\e[7;#{@color};49m"
    end
  end
end
