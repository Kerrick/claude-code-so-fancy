# frozen_string_literal: true

module ClaudeCodeSoFancy
  SpokenName = Data.define(:name)

  class SpokenName
    SEPARATORS = "/_·-"
    AFTER_LOWERCASE_OR_DIGIT = /(?<=[a-z\d])(?=[A-Z])/
    BEFORE_CAPITALIZED_WORD = /(?<=[A-Z])(?=[A-Z][a-z]{2,})/

    def to_s
      name.tr(SEPARATORS, " ")
        .gsub(AFTER_LOWERCASE_OR_DIGIT, " ")
        .gsub(BEFORE_CAPITALIZED_WORD, " ")
        .squeeze(" ").strip
    end
  end
end
