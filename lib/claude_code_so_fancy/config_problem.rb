# frozen_string_literal: true

module ClaudeCodeSoFancy
  ConfigProblem = Data.define(:file, :key, :message)

  class ConfigProblem
    def to_s
      [file, key, message].compact.join(": ")
    end

    # A message can quote text from the file, which may carry control
    # characters that a terminal would read as commands.
    def escaped
      to_s.scrub.gsub(/[[:cntrl:]]/) { |character| character.dump[1..-2].to_s }
    end
  end
end
