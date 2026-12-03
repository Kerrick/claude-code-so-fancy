# frozen_string_literal: true

require "fileutils"
require "json"
require "tmpdir"
require_relative "../test_helper"

# Tests ClaudeCodeSoFancy::SessionRegistry against temporary files and
# made-up process tables.
class SessionRegistryTest < Minitest::Test
  COLORS = [31, 32, 33, 91].freeze
  NAMES = { 31 => "red", 32 => "green", 33 => "yellow", 91 => "bright red" }.freeze
  START = 1_000_000

  def setup
    @dir = Dir.mktmpdir
    @path = File.join(@dir, "sessions.json")
  end

  def teardown
    FileUtils.remove_entry(@dir)
  end

  # A table in which Claude Code runs in each of the given terminals.
  def running_in(*ttys)
    listing = ttys.each_with_index.map { |tty, index| "#{100 + index} 1 #{tty} claude" }
    ProcessListing.table("#{listing.join("\n")}\n")
  end

  def registry(running: %w[ttys001 ttys002 ttys003 ttys004 ttys005], at: START, colors: COLORS, names: NAMES)
    ClaudeCodeSoFancy::SessionRegistry.new(
      path: @path, colors:, color_names: names, processes: running_in(*running), now: Time.at(at)
    )
  end

  def stored = JSON.parse(File.read(@path))

  def test_claim_gives_a_new_pane_its_preferred_color
    assert_equal 32, registry.claim("ttys001", "a/b", 32).color
  end

  def test_claim_records_the_place_and_when_the_pane_was_seen
    entry = registry.claim("ttys001", "a/b", 32)

    assert_equal ["a/b", START], [entry.place, entry.seen]
  end

  def test_claim_gives_the_next_free_color_when_another_pane_holds_the_preferred_one
    registry.claim("ttys001", "a/b", 32)

    assert_equal 33, registry.claim("ttys002", "c/d", 32).color
  end

  def test_claim_wraps_around_the_end_of_the_colors
    registry.claim("ttys001", "a/b", 91)

    assert_equal 31, registry.claim("ttys002", "c/d", 91).color
  end

  def test_claim_skips_every_color_that_is_held
    [32, 33].each_with_index { |color, index| registry.claim("ttys00#{index + 1}", "p", color) }

    assert_equal 91, registry.claim("ttys003", "p", 32).color
  end

  def test_claim_gives_the_preferred_color_again_when_every_color_is_held
    COLORS.each_with_index { |color, index| registry.claim("ttys00#{index + 1}", "p", color) }

    assert_equal 32, registry.claim("ttys005", "p", 32).color
  end

  def test_claim_gives_a_preferred_color_that_is_not_in_the_list_when_free
    assert_equal 45, registry.claim("ttys001", "a/b", 45).color
  end

  def test_claim_starts_from_the_front_when_a_held_preferred_color_is_not_in_the_list
    registry.claim("ttys001", "a/b", 45)

    assert_equal 31, registry.claim("ttys002", "c/d", 45).color
  end

  def test_claim_counts_from_the_first_place_of_a_color_listed_twice
    registry.claim("ttys001", "a/b", 31)

    assert_equal 32, registry(colors: [31, 32, 31, 33]).claim("ttys002", "c/d", 31).color
  end

  def test_claim_keeps_the_color_a_pane_already_has
    registry.claim("ttys001", "a/b", 32)

    assert_equal 32, registry.claim("ttys001", "a/b", 33).color
  end

  def test_claim_updates_the_place_and_when_the_pane_was_seen
    registry.claim("ttys001", "a/b", 32)
    entry = registry(at: START + 5).claim("ttys001", "c/d", 32)

    assert_equal ["c/d", START + 5], [entry.place, entry.seen]
  end

  def test_claim_keeps_the_title_and_tint
    first = registry
    first.claim("ttys001", "a/b", 32)
    first.remember_title("ttys001", "a title")
    first.retint("ttys001", "112233")
    entry = registry.claim("ttys001", "c/d", 32)

    assert_equal ["a title", "112233"], [entry.title, entry.tint]
  end

  def test_a_new_registry_on_the_same_file_sees_what_another_stored
    registry.claim("ttys001", "a/b", 32)

    assert_equal "a/b", registry.entry("ttys001").place
  end

  def test_entry_is_nil_for_an_unknown_pane
    assert_nil registry.entry("ttys001")
  end

  def test_name_is_the_place_when_no_other_pane_shares_it
    registry.claim("ttys001", "a/b", 32)
    registry.claim("ttys002", "c/d", 33)

    assert_equal "a/b", registry.name("ttys001")
  end

  def test_name_adds_the_color_when_another_running_pane_shares_the_place
    registry.claim("ttys001", "a/b", 32)
    registry.claim("ttys002", "a/b", 32)

    assert_equal ["a/b · green", "a/b · yellow"], %w[ttys001 ttys002].map { |pane| registry.name(pane) }
  end

  def test_name_ignores_a_pane_that_shares_the_place_but_runs_nothing
    registry.claim("ttys001", "a/b", 32)
    registry.claim("ttys002", "a/b", 32)

    assert_equal "a/b", registry(running: %w[ttys001]).name("ttys001")
  end

  def test_name_uses_the_color_code_when_the_color_has_no_name
    registry.claim("ttys001", "a/b", 32)
    registry.claim("ttys002", "a/b", 32)

    assert_equal "a/b · 32", registry(names: {}).name("ttys001")
  end

  def test_name_is_nil_for_an_unknown_pane
    assert_nil registry.name("ttys001")
  end

  def test_remember_title_stores_the_title
    registry.claim("ttys001", "a/b", 32)
    registry.remember_title("ttys001", "a title")

    assert_equal "a title", registry.entry("ttys001").title
  end

  def test_remember_title_does_nothing_for_an_unknown_pane
    registry.remember_title("ttys001", "a title")

    assert_nil registry.entry("ttys001")
  end

  def claimed_with_title(title)
    registry.claim("ttys001", "a/b", 32)
    registry.remember_title("ttys001", title)
  end

  def test_a_session_with_no_title_has_none_of_its_own
    registry.claim("ttys001", "a/b", 32)

    assert registry.own_title?("ttys001", nil)
  end

  def test_the_remembered_title_is_its_own
    claimed_with_title("a title")

    assert registry.own_title?("ttys001", "a title")
  end

  def test_the_current_place_alone_is_its_own_title
    claimed_with_title("an old title")

    assert registry.own_title?("ttys001", "a/b")
  end

  def test_any_place_with_a_known_color_name_is_its_own_title
    claimed_with_title("an old title")

    assert registry.own_title?("ttys001", "x/y · bright red")
  end

  def test_a_title_you_gave_is_not_its_own
    claimed_with_title("an old title")

    refute registry.own_title?("ttys001", "my title")
  end

  def test_a_color_name_that_is_not_known_does_not_make_a_title_its_own
    claimed_with_title("an old title")

    refute registry.own_title?("ttys001", "x/y · purple")
  end

  def test_a_color_name_without_the_separator_does_not_make_a_title_its_own
    claimed_with_title("an old title")

    refute registry.own_title?("ttys001", "x/y red")
  end

  def test_no_color_names_make_no_title_its_own
    claimed_with_title("an old title")

    refute registry(names: {}).own_title?("ttys001", "x/y · ")
  end

  def test_no_title_is_its_own_for_an_unknown_pane
    refute registry.own_title?("ttys001", nil)
  end

  def test_ended_says_the_pane_was_tinted_and_forgets_the_tint
    registry.claim("ttys001", "a/b", 32)
    registry.retint("ttys001", "112233")

    assert_equal [true, nil], [registry.ended("ttys001"), registry.entry("ttys001").tint]
  end

  def test_ended_keeps_the_color
    registry.claim("ttys001", "a/b", 32)
    registry.retint("ttys001", "112233")
    registry.ended("ttys001")

    assert_equal 32, registry.entry("ttys001").color
  end

  def test_ended_says_so_when_the_pane_was_not_tinted
    registry.claim("ttys001", "a/b", 32)

    refute registry.ended("ttys001")
  end

  def test_ended_says_so_for_an_unknown_pane
    refute registry.ended("ttys001")
  end

  def test_retint_says_the_tint_changed
    registry.claim("ttys001", "a/b", 32)

    assert_equal [true, "112233"], [registry.retint("ttys001", "112233"), registry.entry("ttys001").tint]
  end

  def test_retint_says_so_when_the_tint_is_the_same
    registry.claim("ttys001", "a/b", 32)
    registry.retint("ttys001", "112233")

    refute registry.retint("ttys001", "112233")
  end

  def test_retint_says_the_tint_changed_when_it_differs
    registry.claim("ttys001", "a/b", 32)
    registry.retint("ttys001", "112233")

    assert registry.retint("ttys001", "445566")
  end

  def test_retint_says_so_for_an_unknown_pane
    refute registry.retint("ttys001", "112233")
  end

  def test_a_pane_without_a_session_keeps_its_entry_for_the_grace_period
    registry.claim("ttys001", "a/b", 32)

    assert_equal 32, registry(running: [], at: START + 599).entry("ttys001").color
  end

  def test_a_pane_without_a_session_is_forgotten_after_the_grace_period
    registry.claim("ttys001", "a/b", 32)

    assert_nil registry(running: [], at: START + 600).entry("ttys001")
  end

  def test_a_pane_with_a_session_is_never_forgotten
    registry.claim("ttys001", "a/b", 32)

    assert_equal 32, registry(at: START + 100_000).entry("ttys001").color
  end

  def test_looks_for_a_session_only_in_panes_seen_before_the_grace_period
    registry.claim("ttys001", "a/b", 32)
    registry(at: START + 300).claim("ttys002", "c/d", 33)
    ps = ProcessListing.new("100 1 ttys001 claude\n")
    later = ClaudeCodeSoFancy::SessionRegistry.new(path: @path, colors: COLORS, color_names: NAMES,
      processes: ClaudeCodeSoFancy::ProcessTable.new(ps), now: Time.at(START + 700))
    later.entry("ttys002")

    assert_equal [%w[-t ttys001]], ps.asked
  end

  def test_a_forgotten_color_is_free_again
    registry.claim("ttys001", "a/b", 32)

    assert_equal 32, registry(running: [], at: START + 600).claim("ttys002", "c/d", 32).color
  end

  def test_a_file_that_is_not_json_counts_as_empty
    File.write(@path, "{not json")

    assert_equal 32, registry.claim("ttys001", "a/b", 32).color
  end

  def test_a_file_whose_json_is_not_an_object_counts_as_empty
    File.write(@path, JSON.generate([["ttys001", { "color" => 32, "place" => "a/b", "seen" => START }]]))

    assert_nil registry.entry("ttys001")
  end

  def test_an_entry_of_the_wrong_shape_is_dropped
    File.write(@path, JSON.generate(
      "ttys001" => "green",
      "ttys002" => { "color" => "32", "place" => "a/b", "seen" => START },
      "ttys003" => { "color" => 32, "place" => 1, "seen" => START },
      "ttys004" => { "color" => 32, "place" => "a/b", "seen" => "now" }
    ))

    assert_equal [nil] * 4, %w[ttys001 ttys002 ttys003 ttys004].map { |pane| registry.entry(pane) }
  end

  def test_a_title_or_tint_of_the_wrong_type_is_dropped
    stored_entry = { "color" => 32, "place" => "a/b", "seen" => START, "title" => 1, "tint" => 2 }
    File.write(@path, JSON.generate("ttys001" => stored_entry))

    assert_equal [nil, nil], [registry.entry("ttys001").title, registry.entry("ttys001").tint]
  end

  def test_the_file_holds_the_entries_as_json
    registry.claim("ttys001", "a/b", 32)

    assert_equal({ "ttys001" => { "color" => 32, "place" => "a/b", "seen" => START } }, stored)
  end

  def test_the_file_holds_the_title_and_tint_once_set
    registry.claim("ttys001", "a/b", 32)
    registry.remember_title("ttys001", "a title")
    registry.retint("ttys001", "112233")

    expected = { "color" => 32, "place" => "a/b", "seen" => START, "title" => "a title", "tint" => "112233" }

    assert_equal expected, stored["ttys001"]
  end

  def test_the_file_shrinks_when_entries_go
    registry.claim("ttys001", "a/b", 32)
    registry(running: [], at: START + 600).entry("ttys001")

    assert_equal({}, stored)
  end

  def test_every_operation_waits_for_the_lock_on_the_file
    registry.claim("ttys001", "a/b", 32)
    File.open(@path) do |holder|
      holder.flock(File::LOCK_SH)
      waiting = Thread.new { registry.entry("ttys001") }

      assert_nil waiting.join(0.05), "finished while another process held the file"
      holder.flock(File::LOCK_UN)
      assert_equal 32, waiting.value.color
    end
  end
end
