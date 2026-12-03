# frozen_string_literal: true

require_relative "test_helper"
require "tmpdir"
require "claude_code_so_fancy/settings_file"

# Tests for ClaudeCodeSoFancy::SettingsFile.
class SettingsFileTest < Minitest::Test
  SettingsFile = ClaudeCodeSoFancy::SettingsFile

  def in_folder
    Dir.mktmpdir("settings-file-test") { |folder| yield Pathname(folder) }
  end

  def file_in(folder, text = nil)
    path = folder.join("settings.json")
    path.write(text) if text
    SettingsFile.new(path)
  end

  def test_locates_the_file_under_the_home_folder
    path = SettingsFile.locate({}, Pathname("/home/me"))

    assert_equal Pathname("/home/me").join(".claude", "settings.json"), path
  end

  def test_locates_the_file_under_the_config_folder_the_environment_names
    path = SettingsFile.locate({ "CLAUDE_CONFIG_DIR" => "/work/claude" }, Pathname("/home/me"))

    assert_equal Pathname("/work/claude").join("settings.json"), path
  end

  def test_ignores_an_empty_config_folder
    path = SettingsFile.locate({ "CLAUDE_CONFIG_DIR" => "" }, Pathname("/home/me"))

    assert_equal Pathname("/home/me").join(".claude", "settings.json"), path
  end

  def test_knows_its_path
    assert_equal Pathname("/a/settings.json"), SettingsFile.new(Pathname("/a/settings.json")).path
  end

  def test_reads_nothing_from_a_file_that_is_absent
    in_folder { |folder| assert_nil file_in(folder).read }
  end

  def test_reads_a_json_object
    in_folder { |folder| assert_equal({ "theme" => "dark" }, file_in(folder, '{"theme": "dark"}').read) }
  end

  def test_refuses_text_that_is_not_json
    in_folder do |folder|
      file = file_in(folder, "{theme: dark")
      error = assert_raises(SettingsFile::Unreadable) { file.read }

      assert_match(/\A#{Regexp.escape(file.path.to_s)} isn't valid JSON: .*line 1/, error.message)
    end
  end

  def test_refuses_an_empty_file
    in_folder { |folder| assert_raises(SettingsFile::Unreadable) { file_in(folder, "").read } }
  end

  def test_refuses_json_that_is_not_an_object
    in_folder do |folder|
      %w[[] null 3 "text"].each do |text|
        file = file_in(folder, text)
        error = assert_raises(SettingsFile::Unreadable) { file.read }

        assert_equal "#{file.path} isn't a JSON object.", error.message
      end
    end
  end

  def test_refuses_a_path_that_is_not_a_file
    in_folder do |folder|
      file = SettingsFile.new(folder)
      error = assert_raises(SettingsFile::Unreadable) { file.read }

      assert_match(/\A#{Regexp.escape(folder.to_s)} could not be read: /, error.message)
    end
  end

  def test_is_an_error_of_the_gem
    assert_operator SettingsFile::Unreadable, :<, ClaudeCodeSoFancy::Error
  end

  def test_writes_two_space_indented_json_with_a_trailing_newline
    in_folder do |folder|
      file = file_in(folder)
      file.write({ "a" => { "b" => [1, "é/"] } })

      assert_equal "{\n  \"a\": {\n    \"b\": [\n      1,\n      \"é/\"\n    ]\n  }\n}\n", file.path.read
    end
  end

  def test_replaces_the_text_of_an_existing_file
    in_folder do |folder|
      file = file_in(folder, "old text that is longer than the new")
      file.write({})

      assert_equal "{}\n", file.path.read
    end
  end

  def test_keeps_the_mode_of_an_existing_file
    in_folder do |folder|
      file = file_in(folder, "{}")
      File.chmod(0o640, file.path)
      before = file.path.stat.mode
      file.write({ "a" => 1 })

      assert_equal before, file.path.stat.mode
    end
  end

  def test_gives_a_new_file_a_mode_that_only_its_owner_can_use
    in_folder do |folder|
      reference = folder.join("reference")
      File.open(reference, File::WRONLY | File::CREAT, 0o600) { |file| file.write("x") }
      file = file_in(folder)
      file.write({})

      assert_equal reference.stat.mode, file.path.stat.mode
    end
  end

  def test_creates_the_folder_when_it_is_missing
    in_folder do |folder|
      file = SettingsFile.new(folder.join("deeper", "settings.json"))
      file.write({})

      assert_equal "{}\n", file.path.read
    end
  end

  def test_leaves_no_temporary_file_beside_it
    in_folder do |folder|
      file_in(folder, "{}").write({ "a" => 1 })

      assert_equal ["settings.json"], folder.children.map { |child| child.basename.to_s }
    end
  end

  def test_leaves_the_old_file_whole_when_the_write_fails
    in_folder do |folder|
      file = file_in(folder, '{"keep": true}')
      broken = { "a" => Float::NAN }

      assert_raises(JSON::GeneratorError) { file.write(broken) }
      assert_equal ['{"keep": true}', ["settings.json"]],
        [file.path.read, folder.children.map { |child| child.basename.to_s }]
    end
  end

  def test_leaves_no_temporary_file_when_the_rename_fails
    in_folder do |folder|
      folder.join("settings.json").mkdir

      assert_raises(SystemCallError) { SettingsFile.new(folder.join("settings.json")).write({}) }
      assert_equal ["settings.json"], folder.children.map { |child| child.basename.to_s }
    end
  end

  def test_writes_through_a_link_to_the_file_it_links_to
    in_folder do |folder|
      real = folder.join("real.json")
      real.write("{}")
      link = folder.join("link.json")
      link.make_symlink(real)
      SettingsFile.new(link).write({ "a" => 1 })

      assert_equal [true, "{\n  \"a\": 1\n}\n"], [link.symlink?, real.read]
    end
  end
end
