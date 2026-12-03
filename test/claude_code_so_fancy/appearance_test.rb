# frozen_string_literal: true

require_relative "../test_helper"

module ClaudeCodeSoFancy
  # Appearance asks the system whether it is dark, with the command and the platform passed in.
  class AppearanceTest < Minitest::Test
    MAC = "arm64-darwin25"

    def test_is_dark_when_the_system_command_prints_dark
      assert_predicate Appearance.current(platform: MAC, command: ["/bin/echo", "Dark"]), :dark?
    end

    def test_is_light_when_the_system_command_prints_anything_else
      refute_predicate Appearance.current(platform: MAC, command: ["/bin/echo", "Darker"]), :dark?
    end

    def test_is_light_when_the_system_command_prints_nothing_because_it_fails
      refute_predicate Appearance.current(platform: MAC, command: ["/bin/sh", "-c", "echo oops >&2; exit 1"]), :dark?
    end

    def test_is_light_when_the_system_command_is_missing
      assert_equal false, Appearance.current(platform: MAC, command: ["/no/such/command"]).dark
    end

    def test_is_light_on_other_systems_without_running_the_command
      refute_predicate Appearance.current(platform: "x86_64-linux", command: ["/bin/echo", "Dark"]), :dark?
    end

    def test_asks_the_macos_defaults_command_by_default
      assert_equal %w[/usr/bin/defaults read -g AppleInterfaceStyle], Appearance::COMMAND
    end

    def test_current_runs_on_this_system
      assert_includes [true, false], Appearance.current.dark?
    end
  end
end
