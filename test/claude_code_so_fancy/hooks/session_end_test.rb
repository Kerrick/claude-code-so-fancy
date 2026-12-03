# frozen_string_literal: true

require_relative "hooks_test_case"

module ClaudeCodeSoFancy
  module Hooks
    # When a session ends, its terminal's background goes back to the theme's.
    class SessionEndTest < HooksTestCase
      RESET = "\e]111\a"

      def end_session(context, **fields) = Dispatcher.new(context).call(input("SessionEnd", reason: "other", **fields))

      def test_resets_the_terminal_background_of_a_pane_that_had_a_tint
        context = build_context
        context.registry.claim("ttys001", "setdef/runbook", 32)
        context.registry.retint("ttys001", "#102030")
        end_session(context)

        assert_equal [["ttys001", RESET]], @terminal.writes
      end

      def test_forgets_the_tint_but_keeps_the_color
        context = build_context
        context.registry.claim("ttys001", "setdef/runbook", 32)
        context.registry.retint("ttys001", "#102030")
        end_session(context)

        assert_equal [32, nil], [context.registry.entry("ttys001").color, context.registry.entry("ttys001").tint]
      end

      def test_prints_nothing
        context = build_context
        context.registry.claim("ttys001", "setdef/runbook", 32)
        context.registry.retint("ttys001", "#102030")

        assert_nil end_session(context)
      end

      def test_leaves_the_terminal_alone_when_the_pane_had_no_tint
        context = build_context
        context.registry.claim("ttys001", "setdef/runbook", 32)
        end_session(context)

        assert_empty @terminal.writes
      end

      def test_leaves_the_terminal_alone_when_the_pane_is_unknown
        end_session(build_context)

        assert_empty @terminal.writes
      end

      def test_forgets_the_tint_of_a_pane_with_no_terminal_without_writing_anywhere
        table = ProcessListing.table("400 1 ?? claude\n500 400 ?? sh\n")
        context = Context.new(config:, registry: registry_for(table), processes: table, parent: PARENT,
          origin: @origin, spawner: @spawner, terminal: @terminal, now: NOON)
        context.registry.claim("pid 400", "setdef/runbook", 32)
        context.registry.retint("pid 400", "#102030")
        end_session(context)

        assert_equal [[], nil], [@terminal.writes, context.registry.entry("pid 400").tint]
      end
    end
  end
end
