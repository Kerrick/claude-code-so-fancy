# frozen_string_literal: true

module ClaudeCodeSoFancy
  ConfigProblem = Data.define(:file, :key, :message)

  class ConfigProblem
    def to_s
      [file, key, message].compact.join(": ")
    end
  end
end
