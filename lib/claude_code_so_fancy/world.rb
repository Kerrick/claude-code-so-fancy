# frozen_string_literal: true

module ClaudeCodeSoFancy
  # What a command touches outside the program, gathered in one place so that
  # a test can pass in fakes.
  World = Data.define(:stdout, :stderr)

  class World
    def self.live = new(stdout: $stdout, stderr: $stderr)
  end
end
