# frozen_string_literal: true

require_relative "hooks_test_case"

module ClaudeCodeSoFancy
  module Hooks
    # When Claude Code would notify you, the computer says which session it is.
    class SpokenAlertTest < HooksTestCase
      VOICES = <<~YAML
        voice:
          colors:
            green: Green Voice
          days:
            - {month: 4, day: 1, voice: Fool Voice}
      YAML

      # A registry that knows a pane's name but not its entry, as when another
      # session's hook forgets the pane between two questions.
      class HalfKnownRegistry
        def initialize(registry) = @registry = registry

        def entry(*) = nil

        def method_missing(...) = @registry.public_send(...)

        def respond_to_missing?(...) = @registry.respond_to?(...)
      end

      def notify(context, type)
        Dispatcher.new(context).call(input("Notification", notification_type: type, message: "Claude is waiting"))
      end

      def world_in(place, **)
        build_context(**).tap { |context| context.registry.claim("ttys001", place, 32) }
      end

      def test_says_that_claude_is_done_when_the_session_has_been_idle
        notify(world_in("setdef/runbook"), "idle_prompt")

        assert_equal [["say", "Claude is done in setdef runbook."]], @spawner.commands
      end

      def test_says_that_claude_needs_you_for_a_permission_prompt
        notify(world_in("setdef/runbook"), "permission_prompt")

        assert_equal [["say", "Claude needs you in setdef runbook."]], @spawner.commands
      end

      def test_says_that_claude_needs_you_for_a_form_from_a_server
        notify(world_in("setdef/runbook"), "elicitation_dialog")

        assert_equal [["say", "Claude needs you in setdef runbook."]], @spawner.commands
      end

      def test_says_that_claude_needs_you_for_a_link_from_a_server
        notify(world_in("setdef/runbook"), "elicitation_url_dialog")

        assert_equal [["say", "Claude needs you in setdef runbook."]], @spawner.commands
      end

      def test_says_nothing_for_other_kinds_of_notification
        %w[auth_success agent_completed quota_auto_resume_fired plugin_notification].each do |type|
          notify(world_in("setdef/runbook"), type)
        end

        assert_empty @spawner.commands
      end

      def test_says_nothing_for_a_notification_with_no_kind
        Dispatcher.new(world_in("setdef/runbook")).call(input("Notification"))

        assert_empty @spawner.commands
      end

      def test_prints_nothing
        assert_nil notify(world_in("setdef/runbook"), "idle_prompt")
      end

      def test_speaks_the_name_with_its_color_when_another_session_shares_the_place
        context = build_context(ttys: %w[ttys001 ttys002])
        context.registry.claim("ttys001", "RatatuiRuby", 32)
        context.registry.claim("ttys002", "RatatuiRuby", 32)
        notify(context, "idle_prompt")

        assert_equal [["say", "Claude is done in Ratatui Ruby green."]], @spawner.commands
      end

      def test_uses_the_voice_for_the_sessions_color
        notify(world_in("setdef/runbook", yaml: VOICES), "idle_prompt")

        assert_equal [["say", "-v", "Green Voice", "Claude is done in setdef runbook."]], @spawner.commands
      end

      def test_uses_the_system_voice_for_a_color_with_no_voice
        context = build_context(yaml: VOICES)
        context.registry.claim("ttys001", "setdef/runbook", 33)
        notify(context, "idle_prompt")

        assert_equal [["say", "Claude is done in setdef runbook."]], @spawner.commands
      end

      def test_uses_the_voice_for_today_over_the_voice_for_the_color
        notify(world_in("setdef/runbook", yaml: VOICES, now: Time.new(2026, 4, 1, 9)), "idle_prompt")

        assert_equal [["say", "-v", "Fool Voice", "Claude is done in setdef runbook."]], @spawner.commands
      end

      def test_uses_the_system_voice_for_a_color_outside_the_palette
        context = build_context(yaml: VOICES)
        context.registry.claim("ttys001", "setdef/runbook", 99)
        notify(context, "idle_prompt")

        assert_equal [["say", "Claude is done in setdef runbook."]], @spawner.commands
      end

      def test_says_nothing_when_the_voice_is_off
        notify(world_in("setdef/runbook", yaml: "features:\n  voice: false\n"), "idle_prompt")

        assert_empty @spawner.commands
      end

      def test_says_nothing_for_an_unknown_pane
        notify(build_context, "idle_prompt")

        assert_empty @spawner.commands
      end

      def test_says_nothing_when_the_pane_has_a_name_but_no_entry
        context = world_in("setdef/runbook")
        notify(context.with(registry: HalfKnownRegistry.new(context.registry)), "idle_prompt")

        assert_empty @spawner.commands
      end

      def test_leaves_control_characters_out_of_the_words
        notify(world_in("a\e]0;x\a/b\nc"), "idle_prompt")

        assert_equal [["say", "Claude is done in a]0;x bc."]], @spawner.commands
      end
    end
  end
end
