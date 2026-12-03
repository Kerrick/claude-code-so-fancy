# frozen_string_literal: true

module ClaudeCodeSoFancy
  module Hooks
    Context = Data.define(:config, :registry, :processes, :parent, :origin, :spawner, :terminal, :now)

    class Context
      def self.build(world, edges)
        now = world.now
        processes = world.processes
        world.folders.state.mkpath
        registry = SessionRegistry.new(path: world.folders.registry_file.to_s, colors: Palette::COLORS,
          color_names: Palette::NAMES, processes:, now:)
        new(config: world.config, registry:, processes:, parent: world.ppid, origin: edges.origin,
          spawner: edges.spawner, terminal: edges.terminal, now:)
      end
    end
  end
end
