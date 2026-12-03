# frozen_string_literal: true

module ClaudeCodeSoFancy
  module PlainText
    CONTROL_CHARACTERS = /[\u0000-\u001f\u007f-\u009f]/

    def self.of(text) = text.gsub(CONTROL_CHARACTERS, "")
  end
end
