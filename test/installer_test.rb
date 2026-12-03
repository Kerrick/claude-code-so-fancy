# frozen_string_literal: true

require_relative "test_helper"
require "claude_code_so_fancy/installer"

# Tests for ClaudeCodeSoFancy::Installer.
class InstallerTest < Minitest::Test
  EXE = "/gems/bin/claude_code_so_fancy"
  STATUS_LINE = { "type" => "command", "command" => "#{EXE} statusline", "refreshInterval" => 5 }.freeze
  MATCHER = "idle_prompt|permission_prompt|elicitation_dialog|elicitation_url_dialog"

  def installer(executable: EXE, replace_status_line: false)
    ClaudeCodeSoFancy::Installer.new(executable:, replace_status_line:)
  end

  def hook(timeout: 5, executable: EXE)
    { "type" => "command", "command" => "#{executable} hook", "timeout" => timeout }
  end

  def group(handler, matcher: nil)
    matcher ? { "matcher" => matcher, "hooks" => [handler] } : { "hooks" => [handler] }
  end

  def everything(executable: EXE)
    {
      "statusLine" => STATUS_LINE.merge("command" => "#{executable} statusline"),
      "hooks" => {
        "SessionStart" => [group(hook(executable:))],
        "UserPromptSubmit" => [group(hook(executable:))],
        "SessionEnd" => [group(hook(timeout: 2, executable:))],
        "Notification" => [group(hook(executable:), matcher: MATCHER)],
      },
    }
  end

  def changes(verb)
    %w[statusLine hooks.SessionStart hooks.UserPromptSubmit hooks.SessionEnd hooks.Notification]
      .map { |name| "#{name}: #{verb}" }
  end

  def test_installs_everything_into_absent_settings
    result = installer.call(nil)

    assert_equal everything, result.settings
    assert_empty result.problems
  end

  def test_installs_everything_into_empty_settings
    assert_equal everything, installer.call({}).settings
  end

  def test_says_each_thing_it_added
    assert_equal changes("added"), installer.call({}).changes
  end

  def test_changes_nothing_the_second_time
    result = installer.call(installer.call({}).settings)

    assert_equal [everything, []], [result.settings, result.changes]
  end

  def test_leaves_the_given_settings_untouched
    given = { "hooks" => { "Stop" => [group({ "type" => "command", "command" => "x" })] } }
    before = given.inspect
    installer.call(given)

    assert_equal before, given.inspect
  end

  def test_keeps_other_settings_and_hooks_in_their_order
    other = group({ "type" => "command", "command" => "notify-me" }, matcher: "Bash")
    given = { "theme" => "dark", "hooks" => { "Stop" => [other], "SessionStart" => [other] }, "model" => "opus" }

    result = installer.call(given)

    assert_equal %w[theme hooks model statusLine], result.settings.keys
    assert_equal %w[Stop SessionStart UserPromptSubmit SessionEnd Notification], result.settings["hooks"].keys
    assert_equal [other, group(hook)], result.settings["hooks"]["SessionStart"]
    assert_equal [other], result.settings["hooks"]["Stop"]
  end

  def test_updates_the_gems_entries_to_the_current_path
    old = "/checkout/exe/claude_code_so_fancy"
    result = installer.call(everything(executable: old))

    assert_equal [everything, changes("updated")], [result.settings, result.changes]
  end

  def test_updates_a_hook_that_sits_beside_another_in_its_group
    mine = hook(executable: "/old/claude_code_so_fancy")
    other = { "type" => "command", "command" => "other" }
    given = { "hooks" => { "SessionStart" => [{ "matcher" => "startup", "hooks" => [other, mine] }] } }

    updated = installer.call(given).settings["hooks"]["SessionStart"]

    assert_equal [{ "matcher" => "startup", "hooks" => [other, hook] }], updated
  end

  def test_keeps_settings_the_person_added_to_the_gems_hook
    mine = hook.merge("statusMessage" => "Telling you", "timeout" => 99)

    updated = installer.call({ "hooks" => { "SessionStart" => [group(mine)] } }).settings["hooks"]["SessionStart"]

    assert_equal [group(hook.merge("statusMessage" => "Telling you"))], updated
  end

  def test_keeps_settings_the_person_added_to_the_gems_status_line
    given = { "statusLine" => STATUS_LINE.merge("padding" => 2, "refreshInterval" => 30) }

    assert_equal STATUS_LINE.merge("padding" => 2), installer.call(given).settings["statusLine"]
  end

  def test_recognizes_the_gem_by_the_end_of_a_windows_path
    given = { "statusLine" => { "type" => "command", "command" => 'C:\Ruby\bin\claude_code_so_fancy statusline' } }

    assert_equal "statusLine: updated", installer.call(given).changes.first
  end

  def test_recognizes_the_gem_by_a_bare_name
    given = { "statusLine" => { "type" => "command", "command" => "claude_code_so_fancy statusline" } }

    assert_equal "statusLine: updated", installer.call(given).changes.first
  end

  def test_does_not_mistake_another_program_for_the_gem
    given = { "statusLine" => { "type" => "command", "command" => "/bin/not_claude_code_so_fancy statusline" } }

    refute_empty installer.call(given).problems
  end

  def test_does_not_mistake_another_subcommand_for_the_gem
    given = { "statusLine" => { "type" => "command", "command" => "#{EXE} statusline --other" } }

    refute_empty installer.call(given).problems
  end

  def test_does_not_take_a_status_line_command_for_a_hook
    given = { "hooks" => { "SessionStart" => [group({ "type" => "command", "command" => "#{EXE} statusline" })] } }

    assert_equal 2, installer.call(given).settings["hooks"]["SessionStart"].length
  end

  def test_does_not_take_a_hook_command_for_a_status_line
    given = { "statusLine" => { "type" => "command", "command" => "#{EXE} hook" } }

    refute_empty installer.call(given).problems
  end

  def test_leaves_another_status_line_and_says_so
    other = { "type" => "command", "command" => "my-status" }
    given = { "statusLine" => other, "theme" => "dark" }

    result = installer.call(given)

    message = "statusLine is already set to `my-status`. Run again with --replace-status-line to replace it."

    assert_equal [given, [], [message]], [result.settings, result.changes, result.problems]
  end

  def test_leaves_a_status_line_that_has_no_command_and_says_so
    result = installer.call({ "statusLine" => { "type" => "command" } })

    assert_equal ["statusLine is already set. Run again with --replace-status-line to replace it."], result.problems
  end

  def test_leaves_a_status_line_that_is_not_an_object
    result = installer.call({ "statusLine" => "my-status" })

    assert_equal ["statusLine is already set. Run again with --replace-status-line to replace it."],
      result.problems
  end

  def test_replaces_another_status_line_when_told_to
    given = { "statusLine" => { "type" => "command", "command" => "my-status", "padding" => 2 } }

    result = installer(replace_status_line: true).call(given)

    assert_equal [STATUS_LINE, "statusLine: replaced", []],
      [result.settings["statusLine"], result.changes.first, result.problems]
  end

  def test_replaces_a_status_line_that_is_not_an_object_when_told_to
    result = installer(replace_status_line: true).call({ "statusLine" => "my-status" })

    assert_equal STATUS_LINE, result.settings["statusLine"]
  end

  def test_leaves_hooks_that_are_not_an_object
    given = { "hooks" => [] }

    result = installer.call(given)

    assert_equal [given, [], ["hooks isn't an object."]], [result.settings, result.changes, result.problems]
  end

  def test_leaves_an_event_that_is_not_a_list
    given = { "hooks" => { "SessionEnd" => {}, "Notification" => "x" } }

    result = installer.call(given)

    assert_equal [given, ["hooks.SessionEnd isn't a list.", "hooks.Notification isn't a list."]],
      [result.settings, result.problems]
  end

  def test_says_every_problem_it_found
    result = installer.call({ "statusLine" => "x", "hooks" => [] })

    assert_equal 2, result.problems.length
  end

  def test_passes_over_groups_and_hooks_of_other_shapes
    odd = ["text", { "matcher" => "x" }, { "hooks" => "text" }, { "hooks" => ["text", { "command" => 3 }, {}] }]

    result = installer.call({ "hooks" => { "SessionStart" => odd } })

    assert_equal [*odd, group(hook)], result.settings["hooks"]["SessionStart"]
  end

  def test_passes_over_groups_of_other_shapes_while_updating_the_gems
    odd = ["text", 3, ["list"], { "matcher" => "x" }, { "hooks" => "text" }]
    mine = group(hook(executable: "/old/claude_code_so_fancy"))

    result = installer.call({ "hooks" => { "SessionStart" => [*odd, mine] } })

    assert_equal [*odd, group(hook)], result.settings["hooks"]["SessionStart"]
  end

  def test_quotes_a_path_with_spaces_for_the_shell
    result = installer(executable: "/My Gems/bin/claude_code_so_fancy").call({})

    assert_equal "/My\\ Gems/bin/claude_code_so_fancy statusline", result.settings["statusLine"]["command"]
  end

  def test_recognizes_its_own_quoted_path_the_next_time
    exe = "/My Gems/bin/claude_code_so_fancy"
    once = installer(executable: exe).call({}).settings

    assert_empty installer(executable: exe).call(once).changes
  end
end
