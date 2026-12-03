# frozen_string_literal: true

require_relative "../test_helper"

module ClaudeCodeSoFancy
  # StatusLine draws the one line Claude Code shows, from values passed in.
  class StatusLineTest < Minitest::Test
    NOW = Time.new(2026, 12, 2, 17, 31, 0, "+00:00") # a Wednesday
    GREEN = 32

    def test_draws_the_clock_the_place_and_unknown_figures_in_reverse_video
      line = render({ "workspace" => { "current_dir" => "/work/app" } }, width: 50)

      assert_equal "\e[7;32m 5:31pm  #{link('/work/app', 'app')}  #{' ' * 15}week ?%  context ?%  \e[0m", line
    end

    def test_stops_padding_when_the_line_has_no_room
      line = render({ "workspace" => { "current_dir" => "/work/app" } }, width: 10)

      assert_equal "\e[7;32m 5:31pm  #{link('/work/app', 'app')}  week ?%  context ?%  \e[0m", line
    end

    def test_measures_the_gap_by_what_shows
      session = {
"workspace" => { "current_dir" => "/work/app" },
"model" => { "display_name" => "opus" },
"context_window" => { "used_percentage" => 100 },
}
      visible = render(session, width: 60).gsub(/\e\[[\d;]*m|\e\]8;;[^\a]*\a/, "")

      assert_equal 60, visible.length
    end

    def test_draws_the_model_initial_last
      line = render({ "workspace" => { "current_dir" => "/w" }, "model" => { "display_name" => "opus" } }, width: 0)

      assert_equal "\e[7;32m 5:31pm  #{link('/w', 'w')}  week ?%  context ?%  O \e[0m", line
    end

    def test_flags_a_problem_after_the_model_initial
      line = render({ "workspace" => { "current_dir" => "/w" }, "model" => { "display_name" => "opus" } }, flagged: true)

      assert_equal "\e[7;32m 5:31pm  #{link('/w', 'w')}  week ?%  context ?%  O ⚠ \e[0m", line
    end

    def test_shows_no_flag_unless_asked
      line = StatusLine.new(Session.new({ "workspace" => { "current_dir" => "/w" } }), GREEN, 0, NOW).to_s

      refute_includes line, "⚠"
    end

    def test_flags_a_problem_when_there_is_no_model_initial
      line = render({ "workspace" => { "current_dir" => "/w" } }, flagged: true)

      assert_equal "\e[7;32m 5:31pm  #{link('/w', 'w')}  week ?%  context ?%  ⚠ \e[0m", line
    end

    def test_counts_the_flag_in_the_width
      visible = render({ "workspace" => { "current_dir" => "/w" } }, width: 60, flagged: true)
        .gsub(/\e\[[\d;]*m|\e\]8;;[^\a]*\a/, "")

      assert_equal 60, visible.length
    end

    def test_leaves_out_a_model_initial_that_is_only_control_characters
      line = render({ "workspace" => { "current_dir" => "/w" }, "model" => { "display_name" => "\e" } }, width: 0)

      assert_equal "\e[7;32m 5:31pm  #{link('/w', 'w')}  week ?%  context ?%  \e[0m", line
    end

    def test_shows_each_known_percentage_with_a_gauge_in_the_other_shade
      session = {
"workspace" => { "current_dir" => "/w" },
"rate_limits" => { "seven_day" => { "used_percentage" => 50 } },
"context_window" => { "used_percentage" => 12.5 },
}

      assert_equal "\e[7;32m 5:31pm  #{link('/w', 'w')}  week 50%#{gauge('▄')}  context 12.5%#{gauge('▁')}  \e[0m",
        render(session, width: 0)
    end

    def test_shows_the_5_hour_allowance_only_when_known
      session = {
"workspace" => { "current_dir" => "/w" },
"rate_limits" => { "five_hour" => { "used_percentage" => 100 } },
}

      assert_equal "\e[7;32m 5:31pm  #{link('/w', 'w')}  5h 100%#{gauge('█')}  week ?%  context ?%  \e[0m",
        render(session, width: 0)
    end

    def test_draws_every_height_of_gauge
      bars = [0, 12.5, 25, 37.5, 50, 62.5, 75, 87.5, 100].map do |used|
        render(percentages(used, used), width: 0)[/context [\d.]+%\e\[27;92;42m(.)/, 1]
      end

      assert_equal [" ", "▁", "▂", "▃", "▄", "▅", "▆", "▇", "█"], bars
    end

    def test_counts_whole_seconds_down
      assert_includes render(cached(expires: NOW + 100.5, ttl: "5m"), width: 0), " 100s#{gauge('▅')} "
    end

    def test_draws_an_empty_gauge_for_nothing_used_and_a_full_one_beyond_the_limit
      assert_includes render(percentages(0, 150), width: 0), "week 0%#{gauge(' ')}  context 150%#{gauge('█')}"
    end

    def test_draws_an_empty_gauge_below_zero
      assert_includes render(percentages(-5, 0), width: 0), "week -5%#{gauge(' ')}"
    end

    def test_rounds_the_gauge_to_the_nearest_eighth
      assert_includes render(percentages(6.25, 18.75), width: 0), "week 6.25%#{gauge('▁')}  context 18.75%#{gauge('▂')}"
    end

    def test_draws_the_gauge_in_the_other_shade_of_each_color
      line = render({ "workspace" => { "current_dir" => "/w" }, "context_window" => { "used_percentage" => 100 } },
        color: 94, width: 0)

      assert_includes line, "\e[27;34;104m█\e[7;94;49m"
    end

    def test_counts_calendar_days_to_a_reset_more_than_a_day_away
      assert_includes render(week_resets(NOW + (3 * 86_400)), width: 0), "week 50%#{gauge('▄')} 3d  "
    end

    def test_counts_calendar_days_not_hours_across_midnight
      assert_includes render(week_resets(Time.new(2026, 12, 4, 0, 10, 0, "+00:00")), width: 0), "week 50%#{gauge('▄')} 2d  "
    end

    def test_counts_calendar_days_in_the_zone_of_the_time_given
      zoned = Time.new(2026, 12, 2, 23, 0, 0, "-08:00")
      reset = Time.new(2026, 12, 3, 20, 0, 0, "-08:00")

      assert_includes render(week_resets(reset), now: zoned, width: 0), " 21h  "
    end

    def test_counts_hours_to_a_reset_tomorrow
      assert_includes render(week_resets(Time.new(2026, 12, 3, 9, 0, 0, "+00:00")), width: 0), "week 50%#{gauge('▄')} 15h  "
    end

    def test_counts_hours_until_only_one_is_left_then_minutes_then_seconds
      {
        7_200 => "2h",
        7_199 => "119m",
        3_600 => "60m",
        120 => "2m",
        119 => "119s",
        61 => "61s",
        60 => "60s",
        1 => "1s",
        0 => "0s",
      }.each do |seconds, shown|
        assert_includes render(week_resets(NOW + seconds), width: 0), "week 50%#{gauge('▄')} #{shown}  ", seconds
      end
    end

    def test_counts_a_reset_that_has_passed_as_no_time_left
      assert_includes render(week_resets(NOW - 90), width: 0), "week 50%#{gauge('▄')} 0s  "
    end

    def test_counts_the_time_to_each_allowance
      session = {
"workspace" => { "current_dir" => "/w" },
"rate_limits" => {
"five_hour" => { "used_percentage" => 100, "resets_at" => (NOW + 7_200).to_i },
"seven_day" => { "used_percentage" => 50, "resets_at" => (NOW + (3 * 86_400)).to_i },
},
}

      assert_includes render(session, width: 0), "5h 100%#{gauge('█')} 2h  week 50%#{gauge('▄')} 3d  "
    end

    def test_shows_a_known_percentage_without_a_reset_time_when_none_is_known
      assert_includes render(percentages(50, 50), width: 0), "week 50%#{gauge('▄')}  context"
    end

    def test_counts_down_the_cache_with_a_gauge_that_fills_as_it_expires
      session = cached(expires: NOW + 100, ttl: "5m")

      assert_includes render(session, width: 0), "context 12.5%#{gauge('▁')} 100s#{gauge('▅')} "
    end

    def test_fills_the_cache_gauge_when_it_has_expired
      assert_includes render(cached(expires: NOW - 5, ttl: "5m"), width: 0), "context 12.5%#{gauge('▁')} 0s#{gauge('█')} "
    end

    def test_fills_the_cache_gauge_when_no_expiry_is_known
      assert_includes render(cached(expires: nil, ttl: "5m"), width: 0), "context 12.5%#{gauge('▁')} 0s#{gauge('█')} "
    end

    def test_empties_the_cache_gauge_when_the_cache_outlasts_its_lifetime
      assert_includes render(cached(expires: NOW + 400, ttl: "5m"), width: 0), "6m#{gauge(' ')} "
    end

    def test_measures_a_one_hour_cache_against_an_hour
      assert_includes render(cached(expires: NOW + 1_800, ttl: "1h"), width: 0), "30m#{gauge('▄')} "
    end

    def test_shows_the_cache_before_the_model_initial
      session = cached(expires: NOW + 100, ttl: "5m").merge("model" => { "display_name" => "sonnet" })

      assert_includes render(session, width: 0), "100s#{gauge('▅')} S "
    end

    def test_links_the_place_to_its_directory_with_percent_encoding
      line = render({ "workspace" => { "current_dir" => "/work/my app/é~_-.x" } }, width: 0)

      assert_includes line, "\e]8;;file:///work/my%20app/%C3%A9~_-.x\aé~_-.x\e]8;;\a"
    end

    def test_removes_control_characters_from_the_place
      session = { "workspace" => { "repo" => { "owner" => "se\e[31mt\u009bdef\x7F", "name" => "run\nbook\r" } } }

      assert_includes render(session, width: 0), "se[31mtdef/runbook\e]8;;\a"
    end

    def test_keeps_control_characters_out_of_the_link
      line = render({ "workspace" => { "current_dir" => "/w\e]52;c;x\a/d\u009b" } }, width: 0)

      assert_includes line, "\e]8;;file:///w%1B%5D52%3Bc%3Bx%07/d%C2%9B\a"
    end

    def test_keeps_the_text_of_a_place_that_is_not_ascii
      assert_includes render({ "workspace" => { "repo" => { "owner" => "é", "name" => "ü" } } }, width: 0), "é/ü"
    end

    private def render(data, color: GREEN, width: 0, now: NOW, flagged: false)
      StatusLine.new(Session.new(data), color, width, now, flagged:).to_s
    end

    private def link(directory, place) = "\e]8;;file://#{directory}\a#{place}\e]8;;\a"

    private def gauge(bar, color: GREEN) = "\e[27;#{Palette.other_shade(color)};#{color + 10}m#{bar}\e[7;#{color};49m"

    private def percentages(week, context)
      {
"workspace" => { "current_dir" => "/w" },
"rate_limits" => { "seven_day" => { "used_percentage" => week } },
"context_window" => { "used_percentage" => context },
}
    end

    private def week_resets(time)
      {
"workspace" => { "current_dir" => "/w" },
"rate_limits" => { "seven_day" => { "used_percentage" => 50, "resets_at" => time.to_i } },
}
    end

    private def cached(expires:, ttl:)
      {
"workspace" => { "current_dir" => "/w" },
"context_window" => { "used_percentage" => 12.5 },
"prompt_cache" => { "caching_observed" => true, "ttl" => ttl, "expires_at" => expires&.to_f },
}
    end
  end
end
