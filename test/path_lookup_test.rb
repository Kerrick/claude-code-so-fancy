# frozen_string_literal: true

require_relative "test_helper"
require "tmpdir"

# Tests for ClaudeCodeSoFancy::PathLookup, with real files in temporary folders.
class PathLookupTest < Minitest::Test
  def setup
    @dir = Pathname(Dir.mktmpdir)
    @dir.join("tool.cmd").write("")
    @dir.join("tool.cmd").chmod(0o755)
    @dir.join("notes.txt").write("")
    @dir.join("notes.txt").chmod(0o644)
    @dir.join("folder.cmd").mkdir
  end

  def teardown
    FileUtils.remove_entry(@dir)
  end

  def test_finds_a_program_in_a_listed_folder
    lookup = ClaudeCodeSoFancy::PathLookup.new([Pathname("/nowhere"), @dir])

    assert lookup.available?("tool.cmd")
  end

  def test_does_not_find_a_file_that_cannot_run
    refute ClaudeCodeSoFancy::PathLookup.new([@dir]).available?("notes.txt")
  end

  def test_does_not_find_a_folder
    refute ClaudeCodeSoFancy::PathLookup.new([@dir]).available?("folder.cmd")
  end

  def test_does_not_find_a_missing_program
    refute ClaudeCodeSoFancy::PathLookup.new([@dir]).available?("absent.cmd")
  end

  def test_finds_nothing_in_no_folders
    refute ClaudeCodeSoFancy::PathLookup.new([]).available?("tool.cmd")
  end

  def test_reads_folders_from_the_path_variable
    path = ["/nowhere", @dir.to_s].join(File::PATH_SEPARATOR)

    assert ClaudeCodeSoFancy::PathLookup.from_env({ "PATH" => path }).available?("tool.cmd")
  end

  def test_an_environment_without_a_path_has_no_programs
    refute ClaudeCodeSoFancy::PathLookup.from_env({}).available?("tool.cmd")
  end

  def test_an_empty_entry_in_the_path_variable_is_not_the_current_folder
    lookup = ClaudeCodeSoFancy::PathLookup.from_env({ "PATH" => ["/nowhere", "", "/nowhere"].join(File::PATH_SEPARATOR) })

    Dir.chdir(@dir) { refute lookup.available?("tool.cmd") }
  end
end
