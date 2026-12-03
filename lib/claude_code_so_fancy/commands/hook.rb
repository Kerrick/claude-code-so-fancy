# frozen_string_literal: true

require_relative "../hooks"

module ClaudeCodeSoFancy
  module Commands
    class Hook
      attr_reader :edges

      def initialize(world, edges = Hooks::Edges.live)
        @world = world
        @edges = edges
      end

      def call(_arguments)
        input = Hooks::Input.parse(@world.stdin.read.to_s)
        output = Hooks::Dispatcher.new(Hooks::Context.build(@world, @edges)).call(input) if Hooks::Dispatcher.handles?(input)
        @world.stdout.puts(output) if output
        0
      rescue => error
        # The error's message could hold a path with control characters.
        @world.stderr.puts("claude_code_so_fancy: hook failed: #{error.class}")
        0
      end
    end
  end
end
