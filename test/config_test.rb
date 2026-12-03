# frozen_string_literal: true

require_relative "test_helper"
require "tmpdir"

# Tests for ClaudeCodeSoFancy::Config: the defaults, each setting, and each
# kind of problem. The folders and the program lookup are passed in, so no test
# depends on the machine it runs on.
class ConfigTest < Minitest::Test
  Programs = Struct.new(:names) do
    def available?(program) = names.include?(program)
  end

  WITH_SAY = Programs.new(["say"])
  WITHOUT_SAY = Programs.new([])

  def folders
    @folders ||= ClaudeCodeSoFancy::Folders.new(home: Pathname("/home/me"), config: Pathname("/cfg"), state: Pathname("/st"))
  end

  def file = folders.config_file.to_s

  def parse(text, programs: WITH_SAY)
    ClaudeCodeSoFancy::Config.parse(text, folders:, programs:)
  end

  def problems(text, programs: WITH_SAY)
    parse(text, programs:).problems.map { |problem| [problem.key, problem.message] }
  end

  def features(config)
    config.features.to_h
  end

  def test_an_empty_file_gives_the_defaults
    config = parse("")

    assert_equal({ status_line: true, titles: true, voice: true, tint: false, usage_file: false }, features(config))
    assert_empty config.problems
  end

  def test_a_file_of_comments_gives_the_defaults
    config = parse("# nothing here yet\n")

    assert_empty config.problems
    assert_equal 0.03, config.tint.strength
  end

  def test_the_defaults_for_settings
    config = parse("")

    assert_equal [{}, []], [config.voice.colors, config.voice.days]
    assert_equal [0.03, nil, nil], [config.tint.strength, config.tint.light_theme, config.tint.dark_theme]
    assert_nil config.usage_file
  end

  def test_exposes_the_folders
    assert_equal folders, parse("").folders
  end

  def test_switches_turn_features_off
    config = parse("features:\n  status_line: false\n  titles: false\n  voice: false\n")

    assert_equal({ status_line: false, titles: false, voice: false, tint: false, usage_file: false }, features(config))
    assert_empty config.problems
  end

  def test_voice_stays_off_without_say_and_says_so
    config = parse("", programs: WITHOUT_SAY)

    refute config.features.voice
    assert_equal [["features.voice", "needs the say program on your PATH"]],
      config.problems.map { |problem| [problem.key, problem.message] }
    assert_equal file, config.problems.first.file
  end

  def test_voice_switched_off_needs_nothing
    assert_empty parse("features:\n  voice: false\n", programs: WITHOUT_SAY).problems
  end

  def test_tint_runs_with_both_themes
    config = parse(<<~YAML)
      features:
        tint: true
      tint:
        strength: 0.1
        light_theme: ~/themes/light.json
        dark_theme: /themes/dark.json
    YAML

    assert config.features.tint
    assert_equal [0.1, Pathname("/home/me").join("themes/light.json"), Pathname("/themes/dark.json")],
      [config.tint.strength, config.tint.light_theme, config.tint.dark_theme]
    assert_empty config.problems
  end

  def test_tint_stays_off_without_themes_and_says_so
    config = parse("features:\n  tint: true\n")

    refute config.features.tint
    assert_equal [["features.tint", "needs tint.light_theme and tint.dark_theme to be set"]],
      problems("features:\n  tint: true\n")
    assert_equal file, config.problems.first.file
  end

  def test_tint_stays_off_with_only_one_theme
    assert_equal [["features.tint", "needs tint.light_theme and tint.dark_theme to be set"]],
      problems("features:\n  tint: true\ntint:\n  light_theme: /a\n")
    assert_equal [["features.tint", "needs tint.light_theme and tint.dark_theme to be set"]],
      problems("features:\n  tint: true\ntint:\n  dark_theme: /a\n")
  end

  def test_tint_switched_off_needs_nothing
    assert_empty problems("tint:\n  strength: 0.5\n")
  end

  def test_a_strength_of_zero_or_one_is_allowed_and_becomes_a_float
    assert_equal [0.0, 1.0], [parse("tint:\n  strength: 0\n").tint.strength, parse("tint:\n  strength: 1\n").tint.strength]
  end

  def test_usage_file_runs_with_a_path
    config = parse("features:\n  usage_file: true\nusage_file:\n  path: ~/usage.json\n")

    assert config.features.usage_file
    assert_equal Pathname("/home/me").join("usage.json"), config.usage_file
    assert_empty config.problems
  end

  def test_usage_file_stays_off_without_a_path_and_says_so
    config = parse("features:\n  usage_file: true\n")

    refute config.features.usage_file
    assert_equal [["features.usage_file", "needs usage_file.path to be set"]],
      config.problems.map { |problem| [problem.key, problem.message] }
  end

  def test_a_path_with_the_switch_off_is_kept
    config = parse("usage_file:\n  path: /u.json\n")

    refute config.features.usage_file
    assert_equal Pathname("/u.json"), config.usage_file
  end

  def test_a_path_that_does_not_start_with_the_home_marker_is_kept_as_written
    assert_equal Pathname("~other/u.json"), parse("usage_file:\n  path: ~other/u.json\n").usage_file
  end

  def test_voices_by_color_and_day
    config = parse(<<~YAML)
      voice:
        colors:
          green: Voice One
          red: Voice Two
        days:
          - month: 4
            day: 1
            voice: Joke Voice
          - {month: 2, day: 29, voice: Leap Voice}
    YAML

    assert_equal({ "green" => "Voice One", "red" => "Voice Two" }, config.voice.colors)
    assert_equal [[4, 1, "Joke Voice"], [2, 29, "Leap Voice"]],
      config.voice.days.map { |day| [day.month, day.day, day.voice] }
    assert_empty config.problems
  end

  def test_empty_sections_give_the_defaults
    config = parse("features:\nvoice:\ntint:\nusage_file:\n")

    assert_empty config.problems
    assert_equal 0.03, config.tint.strength
  end

  def test_a_syntax_error_gives_the_defaults_and_a_problem
    config = parse("features: [unclosed\n")

    assert_equal({ status_line: true, titles: true, voice: true, tint: false, usage_file: false }, features(config))
    assert_equal 1, config.problems.size
    assert_nil config.problems.first.key
    assert_equal file, config.problems.first.file
  end

  def test_an_alias_is_a_problem
    config = parse("voice:\n  colors: &c\n    a: b\n  days: *c\n")

    assert_equal 1, config.problems.size
    assert_empty config.voice.colors
  end

  def test_a_tag_that_would_build_an_object_is_a_problem
    config = parse("features: !ruby/object:Object {}\n")

    assert_equal 1, config.problems.size
    assert config.features.titles
  end

  def test_a_symbol_is_a_problem
    assert_equal 1, parse("usage_file:\n  path: :sym\n").problems.size
  end

  def test_a_date_is_a_problem
    assert_equal 1, parse("usage_file:\n  path: 2020-01-01\n").problems.size
  end

  def test_a_file_that_is_not_a_mapping_is_a_problem
    assert_equal [[nil, "must be a mapping"]], problems("- a\n- b\n")
    assert_equal [[nil, "must be a mapping"]], problems("just text\n")
  end

  def test_unknown_keys_are_problems_and_the_rest_still_applies
    config = parse("bogus: 1\nfeatures:\n  titles: false\n  typo: true\ntint:\n  stength: 1\n")

    refute config.features.titles
    assert_equal [
      [nil, "has an unknown key \"bogus\""],
      ["features", "has an unknown key \"typo\""],
      ["tint", "has an unknown key \"stength\""],
],
      config.problems.map { |problem| [problem.key, problem.message] }
  end

  def test_a_key_that_is_not_a_string_is_unknown
    assert_equal [["voice.colors", "has an unknown key 1"]], problems("voice:\n  colors:\n    1: Voice\n")
  end

  def test_a_section_that_is_not_a_mapping_is_a_problem
    assert_equal [["features", "must be a mapping"]], problems("features: yes please\n")
    assert_equal [["voice.colors", "must be a mapping"]], problems("voice:\n  colors: [a]\n")
  end

  def test_each_section_names_itself_in_its_problems
    assert_equal [["voice", "must be a mapping"]], problems("voice: [a]\n")
    assert_equal [["tint", "must be a mapping"]], problems("tint: [a]\n")
    assert_equal [["usage_file", "must be a mapping"]], problems("usage_file: [a]\n")
    assert_equal [["voice", "has an unknown key \"x\""]], problems("voice:\n  x: 1\n")
    assert_equal [["usage_file", "has an unknown key \"x\""]], problems("usage_file:\n  x: 1\n")
    assert_equal [["tint.light_theme", "must be a non-empty string"]], problems("tint:\n  light_theme: 5\n")
    assert_equal [["tint.dark_theme", "must be a non-empty string"]], problems("tint:\n  dark_theme: 5\n")
  end

  def test_a_switch_that_is_not_true_or_false_keeps_its_default
    config = parse("features:\n  titles: \"no\"\n  voice: 0\n")

    assert config.features.titles
    assert_equal [["features.titles", "must be true or false"], ["features.voice", "must be true or false"]],
      config.problems.map { |problem| [problem.key, problem.message] }
  end

  def test_a_strength_outside_zero_to_one_or_not_a_number_keeps_its_default
    ["1.5", "-0.1", "high", "true", ".nan"].each do |value|
      config = parse("tint:\n  strength: #{value}\n")

      assert_equal 0.03, config.tint.strength, value
      assert_equal [["tint.strength", "must be a number from 0 to 1"]],
        config.problems.map { |problem| [problem.key, problem.message] }, value
    end
  end

  def test_a_path_or_voice_that_is_not_a_nonempty_string_is_a_problem
    assert_equal [["usage_file.path", "must be a non-empty string"]], problems("usage_file:\n  path: 5\n")
    assert_equal [["usage_file.path", "must be a non-empty string"]], problems("usage_file:\n  path: \"\"\n")
    assert_equal [["voice.colors.green", "must be a non-empty string"]],
      problems("voice:\n  colors:\n    green: [x]\n")
    assert_equal [["voice.colors.green", "must be a non-empty string"]],
      problems("voice:\n  colors:\n    green: \"\"\n")
  end

  def test_a_day_that_is_not_a_real_date_is_skipped_with_a_problem
    bad = [
      "{month: 2, day: 30, voice: V}",
      "{month: 13, day: 1, voice: V}",
      "{month: 4, day: 1}",
      "{month: 4, voice: V}",
      "{day: 1, voice: V}",
      "{month: x, day: 1, voice: V}",
      "{month: 4, day: 1.5, voice: V}",
      "{month: -1, day: 1, voice: V}",
      "{month: 4, day: -1, voice: V}",
      "{month: 4, day: 0, voice: V}",
      "{month: 0, day: 1, voice: V}",
      "{month: 4, day: 1, voice: ''}",
      "text",
    ]
    bad.each do |entry|
      config = parse("voice:\n  days:\n    - #{entry}\n")

      assert_empty config.voice.days, entry
      assert_equal [["voice.days[0]", "must be a mapping of a month, a day of that month, and a voice"]],
        config.problems.map { |problem| [problem.key, problem.message] }, entry
    end
  end

  def test_a_good_day_survives_a_bad_one
    config = parse("voice:\n  days:\n    - {month: 2, day: 30, voice: V}\n    - {month: 4, day: 1, voice: W}\n")

    assert_equal [[4, 1, "W"]], config.voice.days.map { |day| [day.month, day.day, day.voice] }
    assert_equal [["voice.days[0]", "must be a mapping of a month, a day of that month, and a voice"]],
      config.problems.map { |problem| [problem.key, problem.message] }
  end

  def test_unknown_key_in_a_day_is_a_problem
    assert_equal [["voice.days[0]", "has an unknown key \"year\""]],
      problems("voice:\n  days:\n    - {month: 4, day: 1, voice: V, year: 2000}\n")
  end

  def test_days_that_are_not_a_list_is_a_problem
    assert_equal [["voice.days", "must be a list"]], problems("voice:\n  days: soon\n")
    assert_empty parse("voice:\n  days: soon\n").voice.days
  end

  def test_problems_read_as_one_line_naming_the_file_and_the_key
    problem = parse("features:\n  titles: 1\n").problems.first

    assert_equal "#{file}: features.titles: must be true or false", problem.to_s
  end

  def test_a_problem_with_no_key_reads_without_one
    assert_equal "#{file}: must be a mapping", parse("- a\n").problems.first.to_s
  end

  def test_each_problem_is_reported_once_per_load
    assert_equal 2, parse("features:\n  titles: 1\n  voice: 1\n").problems.size
  end
end

# Tests for ClaudeCodeSoFancy::Config.load, which reads the file from disk.
class ConfigLoadTest < Minitest::Test
  Programs = Struct.new(:names) do
    def available?(program) = names.include?(program)
  end

  def setup
    @dir = Pathname(Dir.mktmpdir)
    @folders = ClaudeCodeSoFancy::Folders.new(home: @dir, config: @dir.join("config"), state: @dir.join("state"))
    @programs = Programs.new(["say"])
  end

  def teardown
    FileUtils.remove_entry(@dir)
  end

  def load_config
    ClaudeCodeSoFancy::Config.load(@folders, programs: @programs)
  end

  def test_a_missing_file_means_the_defaults_without_problems
    config = load_config

    assert_empty config.problems
    assert config.features.status_line
  end

  def test_reads_the_file_in_the_config_folder
    @folders.config.mkpath
    @folders.config_file.write("features:\n  titles: false\n")

    refute load_config.features.titles
  end

  def test_a_file_that_cannot_be_read_means_the_defaults_and_a_problem
    @folders.config_file.mkpath

    config = load_config

    assert config.features.titles
    assert_equal 1, config.problems.size
    assert_equal [@folders.config_file.to_s, nil], [config.problems.first.file, config.problems.first.key]
    assert_match(/\Acould not be read: /, config.problems.first.message)
  end

  def test_a_file_that_is_not_text_is_a_problem_not_a_crash
    @folders.config.mkpath
    @folders.config_file.binwrite("features:\n  titles: \xFF\xFE\n")

    config = load_config

    assert config.features.titles
    assert_equal 1, config.problems.size
  end
end
