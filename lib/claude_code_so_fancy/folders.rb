# frozen_string_literal: true

require "etcetera"

module ClaudeCodeSoFancy
  Folders = Data.define(:home, :config, :state)

  class Folders
    def self.discover
      from_strategy(Etcetera.choose_app_strategy(Etcetera::AppStrategyArgs.new(app_name: "claude-code-so-fancy")))
    end

    def self.from_strategy(strategy)
      new(home: strategy.home_dir, config: strategy.config_dir, state: strategy.state_dir || strategy.data_dir)
    end

    def config_file
      config.join("config.yml")
    end

    def registry_file
      state.join("sessions.json")
    end
  end
end
