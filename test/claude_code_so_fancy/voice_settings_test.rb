# frozen_string_literal: true

require_relative "../test_helper"

module ClaudeCodeSoFancy
  # VoiceSettings picks the voice for a color on a day.
  class VoiceSettingsTest < Minitest::Test
    APRIL_FIRST = Time.new(2026, 4, 1, 12)
    ORDINARY_DAY = Time.new(2026, 12, 2, 12)

    def settings(colors: { "green" => "Green Voice" }, days: [DayVoice.new(month: 4, day: 1, voice: "Fool Voice")])
      VoiceSettings.new(colors:, days:)
    end

    def test_picks_the_voice_for_the_color
      assert_equal "Green Voice", settings.voice_for("green", ORDINARY_DAY)
    end

    def test_picks_no_voice_for_a_color_with_none
      assert_nil settings.voice_for("red", ORDINARY_DAY)
    end

    def test_picks_no_voice_for_an_unknown_color
      assert_nil settings.voice_for(nil, ORDINARY_DAY)
    end

    def test_lets_the_voice_for_the_day_win
      assert_equal "Fool Voice", settings.voice_for("green", APRIL_FIRST)
    end

    def test_lets_the_voice_for_the_day_win_for_a_color_with_none
      assert_equal "Fool Voice", settings.voice_for("red", APRIL_FIRST)
    end

    def test_matches_the_month_as_well_as_the_day
      assert_equal "Green Voice", settings.voice_for("green", Time.new(2026, 5, 1))
    end

    def test_matches_the_day_as_well_as_the_month
      assert_equal "Green Voice", settings.voice_for("green", Time.new(2026, 4, 2))
    end

    def test_takes_the_first_of_two_voices_listed_for_one_day
      days = [DayVoice.new(month: 4, day: 1, voice: "First"), DayVoice.new(month: 4, day: 1, voice: "Second")]

      assert_equal "First", settings(days:).voice_for("green", APRIL_FIRST)
    end

    def test_picks_no_voice_when_nothing_is_set
      assert_nil settings(colors: {}, days: []).voice_for("green", APRIL_FIRST)
    end
  end
end
