# frozen_string_literal: true

require_relative "../test_helper"
require "fileutils"
require "tmpdir"

module ClaudeCodeSoFancy
  # Tint mixes a theme's background toward one of its palette colors.
  class TintTest < Minitest::Test
    DARK = <<~THEME
      # background = #aaaaaa
      palette = 1=#305070
      palette = 9=#ffffff
      palette = 12=#000000
      palette = 8=#102030
      # palette = 1=#999999
      background = #102030
      foreground = #eeeeee
    THEME
    LIGHT = <<~THEME
      palette = 1=#ffffff
      background = #000000
    THEME

    def setup
      @dir = Pathname(Dir.mktmpdir)
      @dark = write("dark", DARK)
      @light = write("light", LIGHT)
    end

    def teardown
      FileUtils.remove_entry(@dir)
    end

    def write(name, text) = @dir.join(name).tap { |path| path.write(text) }

    def tint(strength: 0.5, light: @light, dark: @dark)
      Tint.new(TintSettings.new(strength:, light_theme: light, dark_theme: dark))
    end

    def test_mixes_the_dark_themes_background_toward_the_palette_color_by_the_strength
      assert_equal "#203850", tint.hex(31, dark: true)
    end

    def test_mixes_the_light_themes_background_in_a_light_appearance
      assert_equal "#808080", tint.hex(31, dark: false)
    end

    def test_is_the_background_at_strength_zero_and_the_palette_color_at_strength_one
      assert_equal "#102030", tint(strength: 0.0).hex(31, dark: true)
      assert_equal "#305070", tint(strength: 1.0).hex(31, dark: true)
    end

    def test_finds_a_bright_color_in_the_palettes_second_row
      assert_equal "#889098", tint.hex(91, dark: true)
    end

    def test_finds_bright_black_at_palette_index_eight_where_the_second_row_starts
      assert_equal "#102030", tint(strength: 1.0).hex(90, dark: true)
    end

    def test_finds_bright_blue_at_palette_index_twelve
      assert_equal "#081018", tint.hex(94, dark: true)
    end

    def test_finds_every_color_of_the_palette
      lines = Palette::COLORS.map { |code| "palette = #{(code < 90) ? code - 30 : code - 82}=#ffffff" }
      theme = write("full", "background = #000000\n#{lines.join("\n")}\n")

      Palette::COLORS.each { |code| assert_equal "#ffffff", tint(strength: 1.0, dark: theme).hex(code, dark: true) }
    end

    def test_raises_when_the_theme_has_no_background
      theme = write("bare", "palette = 1=#305070\n")

      error = assert_raises(Tint::ThemeError) { tint(dark: theme).hex(31, dark: true) }
      assert_equal "the theme has no background", error.message
    end

    def test_raises_when_the_theme_has_no_palette_entry_for_the_color
      error = assert_raises(Tint::ThemeError) { tint.hex(32, dark: true) }
      assert_equal "the theme has no palette entry for the color", error.message
    end

    def test_raises_when_a_line_has_a_color_that_is_not_six_hex_digits
      theme = write("short", "background = #123\npalette = 1=#305070\n")
      other = write("short_ink", "background = #102030\npalette = 1=#3050\n")

      assert_raises(Tint::ThemeError) { tint(dark: theme).hex(31, dark: true) }
      assert_raises(Tint::ThemeError) { tint(dark: other).hex(31, dark: true) }
    end

    def test_raises_when_the_theme_cannot_be_read
      assert_raises(Errno::ENOENT) { tint(dark: @dir.join("missing")).hex(31, dark: true) }
    end

    def test_raises_when_no_theme_is_set_for_the_appearance
      error = assert_raises(Tint::ThemeError) { tint(light: nil).hex(31, dark: false) }
      assert_equal "no theme is set", error.message
      assert_raises(Tint::ThemeError) { tint(dark: nil).hex(31, dark: true) }
    end

    def test_reads_only_the_theme_for_the_appearance
      assert_equal "#203850", tint(light: @dir.join("missing")).hex(31, dark: true)
    end
  end
end
