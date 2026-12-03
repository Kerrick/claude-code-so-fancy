# frozen_string_literal: true

require_relative "test_helper"

# Tests for ClaudeCodeSoFancy::Folders.
class FoldersTest < Minitest::Test
  Strategy = Struct.new(:home_dir, :config_dir, :state_dir, :data_dir)

  def strategy(state_dir: Pathname("/state"))
    Strategy.new(Pathname("/home"), Pathname("/config"), state_dir, Pathname("/data"))
  end

  def test_takes_the_strategys_folders
    folders = ClaudeCodeSoFancy::Folders.from_strategy(strategy)

    assert_equal [Pathname("/home"), Pathname("/config"), Pathname("/state")],
      [folders.home, folders.config, folders.state]
  end

  def test_falls_back_to_the_data_folder_when_the_strategy_has_no_state_folder
    folders = ClaudeCodeSoFancy::Folders.from_strategy(strategy(state_dir: nil))

    assert_equal Pathname("/data"), folders.state
  end

  def test_names_the_configuration_file
    folders = ClaudeCodeSoFancy::Folders.from_strategy(strategy)

    assert_equal Pathname("/config").join("config.yml"), folders.config_file
  end

  def test_names_the_registry_file_in_the_state_folder
    folders = ClaudeCodeSoFancy::Folders.from_strategy(strategy)

    assert_equal folders.state.join("sessions.json"), folders.registry_file
  end

  def test_discover_finds_folders_named_for_the_app
    folders = ClaudeCodeSoFancy::Folders.discover

    assert_equal %w[claude-code-so-fancy claude-code-so-fancy],
      [folders.config.basename.to_s, folders.state.basename.to_s]
  end
end
