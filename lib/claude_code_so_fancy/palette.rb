# frozen_string_literal: true

require "zlib"

module ClaudeCodeSoFancy
  module Palette
    BASE_HUES = [31, 32, 33, 35, 36, 94].freeze
    BRIGHTS = [91, 92, 93, 95, 96].freeze
    COLORS = (BASE_HUES + BRIGHTS).freeze

    NAMES = {
      31 => "red",
      32 => "green",
      33 => "yellow",
      35 => "magenta",
      36 => "cyan",
      94 => "blue",
      91 => "bright red",
      92 => "bright green",
      93 => "bright yellow",
      95 => "bright magenta",
      96 => "bright cyan",
    }.freeze

    # Code 34, the dark blue, is left out of COLORS because it reads badly on
    # a dark background, but it is still 94's other shade.
    OTHER_SHADES = { 31 => 91, 32 => 92, 33 => 93, 35 => 95, 36 => 96, 94 => 34 }
      .then { |pairs| pairs.merge(pairs.invert) }.freeze

    def self.name(code) = NAMES.fetch(code)

    def self.other_shade(code) = OTHER_SHADES.fetch(code)

    def self.preferred(place) = BASE_HUES.fetch(Zlib.crc32(place) % BASE_HUES.size)
  end
end
