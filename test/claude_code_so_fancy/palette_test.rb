# frozen_string_literal: true

require_relative "../test_helper"

module ClaudeCodeSoFancy
  # Palette is the set of colors a session's line can have.
  class PaletteTest < Minitest::Test
    def test_lists_the_six_base_hues_before_the_five_brights
      assert_equal [31, 32, 33, 35, 36, 94, 91, 92, 93, 95, 96], Palette::COLORS
    end

    def test_names_every_color
      names = Palette::COLORS.map { |code| Palette.name(code) }

      assert_equal [
        "red",
        "green",
        "yellow",
        "magenta",
        "cyan",
        "blue",
        "bright red",
        "bright green",
        "bright yellow",
        "bright magenta",
        "bright cyan",
], names
    end

    def test_gives_the_other_shade_of_each_hue
      pairs = Palette::COLORS.to_h { |code| [code, Palette.other_shade(code)] }

      assert_equal({
31 => 91,
32 => 92,
33 => 93,
35 => 95,
36 => 96,
94 => 34,
91 => 31,
92 => 32,
93 => 33,
95 => 35,
96 => 36,
}, pairs)
    end

    def test_gives_the_other_shade_of_the_left_out_blue
      assert_equal 94, Palette.other_shade(34)
    end

    def test_rejects_a_code_outside_the_palette
      assert_raises(KeyError) { Palette.name(34) }
      assert_raises(KeyError) { Palette.other_shade(30) }
    end

    def test_prefers_a_base_hue_picked_by_the_checksum_of_the_place
      assert_equal 31, Palette.preferred("setdef/runbook")
      assert_equal 35, Palette.preferred("a")
      assert_equal 94, Palette.preferred("b")
      assert_equal 32, Palette.preferred("Kerrick/claude-code-so-fancy")
    end

    def test_prefers_a_color_for_an_empty_place
      assert_includes Palette::BASE_HUES, Palette.preferred("")
    end
  end
end
