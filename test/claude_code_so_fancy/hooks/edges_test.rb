# frozen_string_literal: true

require_relative "../../test_helper"

module ClaudeCodeSoFancy
  module Hooks
    # Edges.live holds the real objects that touch the computer.
    class EdgesTest < Minitest::Test
      def test_live_asks_git_starts_programs_and_writes_to_the_terminals_in_dev
        edges = Edges.live

        assert_equal [Git, Spawner, Terminal, Pathname("/dev")],
          [edges.origin.class, edges.spawner.class, edges.terminal.class, edges.terminal.devices]
      end
    end
  end
end
