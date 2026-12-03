# frozen_string_literal: true

require_relative "hooks_test_case"

module ClaudeCodeSoFancy
  module Hooks
    # When a session starts, and when you send a message, it is named after its place.
    class TitlesTest < HooksTestCase
      PLACE = "setdef/runbook"
      REMOTE = "git@github.com:setdef/runbook.git"

      # A registry that gives a pane's title but not the pane, as when another
      # session's hook forgets the pane between two questions.
      class VanishingRegistry
        def initialize(registry) = @registry = registry

        def own_title?(*) = true

        def name(*) = nil

        def method_missing(...) = @registry.public_send(...)

        def respond_to_missing?(...) = @registry.respond_to?(...)
      end

      def title_json(event, title)
        JSON.generate(hookSpecificOutput: { hookEventName: event, sessionTitle: title })
      end

      def start(context, **fields) = Dispatcher.new(context).call(input("SessionStart", source: "startup", **fields))

      def submit(context, **fields) = Dispatcher.new(context).call(input("UserPromptSubmit", prompt: "hi", **fields))

      def test_names_a_session_that_starts_after_the_owner_and_name_of_its_origin_remote
        @origin = FakeOrigin.new("/work/app" => REMOTE)

        assert_equal title_json("SessionStart", PLACE), start(build_context, cwd: "/work/app")
      end

      def test_names_a_session_in_a_folder_with_no_remote_after_the_folder
        assert_equal title_json("SessionStart", "app"), start(build_context, cwd: "/work/app")
      end

      def test_claims_the_pane_with_the_color_its_place_prefers
        @origin = FakeOrigin.new("/work/app" => REMOTE)
        context = build_context
        start(context, cwd: "/work/app")

        assert_equal [Palette.preferred(PLACE), PLACE], context.registry.entry("ttys001").then { |entry| [entry.color, entry.place] }
      end

      def test_remembers_the_title_it_gave
        context = build_context
        start(context, cwd: "/work/app")

        assert_equal "app", context.registry.entry("ttys001").title
      end

      def test_names_a_session_again_when_you_send_a_message
        context = build_context
        context.registry.claim("ttys001", "app", 32)

        assert_equal title_json("UserPromptSubmit", "app"), submit(context, cwd: "/work/app")
      end

      def test_claims_a_pane_only_when_a_session_starts
        context = build_context
        submit(context, cwd: "/work/app")

        assert_nil context.registry.entry("ttys001")
      end

      def test_prints_nothing_for_a_start_with_no_folder
        assert_nil start(build_context)
      end

      def test_leaves_a_title_that_you_gave_alone
        context = build_context
        output = start(context, cwd: "/work/app", session_title: "my own title")

        assert_nil output
        assert_nil context.registry.entry("ttys001").title
      end

      def test_prints_nothing_when_the_title_is_already_right
        assert_nil start(build_context, cwd: "/work/app", session_title: "app")
      end

      def test_remembers_a_title_that_is_already_right
        context = build_context
        start(context, cwd: "/work/app", session_title: "app")

        assert_equal "app", context.registry.entry("ttys001").title
      end

      def test_replaces_a_title_it_gave_when_the_name_changes
        context = build_context(ttys: %w[ttys001 ttys002])
        start(context, cwd: "/work/app")
        context.registry.claim("ttys002", "app", 33)
        expected = title_json("UserPromptSubmit", "app · #{Palette.name(context.registry.entry('ttys001').color)}")

        assert_equal expected, submit(context, session_title: "app")
      end

      def test_replaces_a_title_that_is_a_place_and_a_color
        context = build_context(ttys: %w[ttys001 ttys002])
        context.registry.claim("ttys001", "app", 32)
        context.registry.claim("ttys002", "app", 32)

        assert_equal title_json("UserPromptSubmit", "app · green"), submit(context, session_title: "app · red")
      end

      def test_remembers_the_new_title
        context = build_context(ttys: %w[ttys001 ttys002])
        context.registry.claim("ttys001", "app", 32)
        context.registry.claim("ttys002", "app", 32)
        submit(context, session_title: "app")

        assert_equal "app · green", context.registry.entry("ttys001").title
      end

      def test_does_nothing_when_titles_are_off
        context = build_context(yaml: "features:\n  titles: false\n")

        assert_nil start(context, cwd: "/work/app")
        assert_nil context.registry.entry("ttys001")
      end

      def test_prints_nothing_for_a_message_from_an_unknown_pane
        assert_nil submit(build_context)
      end

      def test_prints_nothing_when_the_pane_has_no_name
        context = build_context
        context = context.with(registry: VanishingRegistry.new(context.registry))

        assert_nil submit(context)
      end

      def test_removes_control_characters_from_the_title
        context = build_context
        output = start(context, cwd: "/work/a\e]0;x\ab")

        assert_equal [title_json("SessionStart", "a]0;xb"), "a]0;xb"], [output, context.registry.entry("ttys001").title]
      end
    end
  end
end
