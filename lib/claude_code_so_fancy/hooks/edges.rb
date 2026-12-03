# frozen_string_literal: true

require_relative "git"
require_relative "spawner"
require_relative "terminal"

module ClaudeCodeSoFancy
  module Hooks
    Edges = Data.define(:origin, :spawner, :terminal)

    class Edges
      DEVICES = Pathname("/dev")

      def self.live = new(origin: Git.new, spawner: Spawner.new, terminal: Terminal.new(DEVICES))
    end
  end
end
