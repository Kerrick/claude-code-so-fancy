# frozen_string_literal: true

require_relative "hooks_test_case"

module ClaudeCodeSoFancy
  module Hooks
    # The dispatcher gives each event to the code that handles it.
    class DispatcherTest < HooksTestCase
      def test_does_nothing_for_an_event_it_does_not_handle
        context = build_context
        context.registry.claim("ttys001", "app", 32)
        outputs = %w[Stop PreToolUse PostToolUse SubagentStop PreCompact].map do |event|
          Dispatcher.new(context).call(input(event, cwd: "/work/app"))
        end

        assert_equal [[nil] * 5, []], [outputs, @spawner.commands + @terminal.writes]
      end

      def test_does_nothing_for_input_with_no_event
        assert_nil Dispatcher.new(build_context).call(Input.new({}))
      end

      def test_does_nothing_when_no_claude_code_runs_above_the_hook
        table = ProcessListing.table("500 1 ttys001 sh\n")
        context = build_context.with(processes: table)

        assert_nil Dispatcher.new(context).call(input("SessionStart", cwd: "/work/app"))
        assert_nil context.registry.entry("ttys001")
      end

      def test_finds_claude_code_above_the_process_that_ran_the_hook
        context = build_context.with(parent: 501, processes: ProcessListing.table("400 1 ttys001 claude\n500 400 ttys001 sh\n501 500 ttys001 ruby\n"))
        Dispatcher.new(context).call(input("SessionStart", cwd: "/work/app"))

        assert_equal "app", context.registry.entry("ttys001").place
      end
    end
  end
end
