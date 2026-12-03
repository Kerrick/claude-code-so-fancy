# frozen_string_literal: true

require_relative "test_helper"
require "rbconfig"
require "tmpdir"
require "claude_code_so_fancy/settings_file"

# The test process never reaches the real home folder, so a bug or a mutant
# can't write to the real settings, configuration, or state.
class TestHomeTest < Minitest::Test
  def inside?(path)
    path.to_s.start_with?("#{TestHome.root}#{File::SEPARATOR}")
  end

  def test_the_folders_that_the_program_discovers_are_inside_the_temporary_home
    folders = ClaudeCodeSoFancy::Folders.discover

    assert_equal [true] * 3, [folders.home, folders.config, folders.state].map { |folder| inside?(folder) }
  end

  def test_the_settings_path_is_inside_the_temporary_home
    path = ClaudeCodeSoFancy::SettingsFile.locate(ENV.to_h, ClaudeCodeSoFancy::Folders.discover.home)

    assert inside?(path), path
  end

  def test_every_variable_that_names_a_folder_points_inside_the_temporary_home
    assert_equal [], TestHome::VARIABLES.reject { |name| inside?(ENV.fetch(name)) }
  end

  def test_the_environment_for_a_child_process_is_built_from_the_temporary_home
    assert_equal TestHome::VARIABLES.sort, TestHome.environment.keys.sort
    assert_equal TestHome.environment, ENV.to_h.slice(*TestHome::VARIABLES)
  end

  def test_a_child_process_takes_the_temporary_home_and_the_overrides_of_the_test
    environment = TestHome.child_environment("HOME" => "/elsewhere", "COLUMNS" => "60")

    assert_equal ["/elsewhere", "60", TestHome.environment["XDG_STATE_HOME"]],
      environment.values_at("HOME", "COLUMNS", "XDG_STATE_HOME")
  end

  def test_the_process_works_in_the_temporary_home_so_a_relative_path_never_reaches_the_project
    assert_equal TestHome.environment.fetch("HOME"), Dir.pwd
  end

  def test_sweeping_deletes_the_homes_of_processes_that_have_ended_and_nothing_else
    Dir.mktmpdir do |parent|
      ended = Process.spawn(RbConfig.ruby, "-e", "")
      Process.wait(ended)
      names = ["#{TestHome::PREFIX}-#{ended}-a", "#{TestHome::PREFIX}-#{Process.pid}-b", "other-#{ended}-c"]
      names.each { |name| FileUtils.mkdir(File.join(parent, name)) }

      TestHome.sweep(parent)

      assert_equal names.drop(1), Dir.children(parent).sort_by { |name| names.index(name) }
    end
  end
end
