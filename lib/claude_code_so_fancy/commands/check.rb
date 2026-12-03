# frozen_string_literal: true

require_relative "../config_problem"

module ClaudeCodeSoFancy
  module Commands
    # Prints what is wrong with the configuration.
    class Check
      def initialize(world)
        @world = world
      end

      def call(_arguments)
        problems = @world.config.problems
        if problems.empty?
          @world.stdout.puts("The configuration has no problems.")
          return 0
        end

        problems.each { |problem| @world.stdout.puts(problem.escaped) }
        1
      end
    end
  end
end
