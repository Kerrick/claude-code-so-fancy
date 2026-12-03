# frozen_string_literal: true

require_relative "tint_settings"

module ClaudeCodeSoFancy
  # A terminal background that carries a faint wash of a session's color.
  class Tint
    # A theme file that can't give the tint what it needs.
    class ThemeError < StandardError
    end

    BACKGROUND = /^background = #(\h{6})/
    PALETTE = /^palette = (\d+)=#(\h{6})/
    private_constant :BACKGROUND, :PALETTE

    def initialize(settings)
      @settings = settings
    end

    def hex(code, dark:)
      theme = File.read(path(dark))
      background = theme[BACKGROUND, 1] or raise ThemeError, "the theme has no background"
      ink = palette(theme)[index(code)] or raise ThemeError, "the theme has no palette entry for the color"
      "##{mix(rgb(background), rgb(ink))}"
    end

    private def path(dark)
      (dark ? @settings.dark_theme : @settings.light_theme) or raise ThemeError, "no theme is set"
    end

    private def palette(theme)
      entries = theme.scan(PALETTE) #: Array[[String, String]]
      entries.to_h { |number, color| [number.to_i, color] }
    end

    # The first row of the 16-color palette holds the base hues, which SGR
    # codes 30 to 37 number, and the second holds the bright ones, 90 to 97.
    private def index(code) = (code < 90) ? code - 30 : code - 90 + 8

    private def rgb(hex)
      pairs = hex.scan(/\h\h/) #: Array[String]
      pairs.map { |pair| pair.to_i(16) }
    end

    private def mix(base, ink)
      base.each_with_index.map do |from, channel|
        format("%02x", (from + ((ink.fetch(channel) - from) * @settings.strength)).round)
      end.join
    end
  end
end
