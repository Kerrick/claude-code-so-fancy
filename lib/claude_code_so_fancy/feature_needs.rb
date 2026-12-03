# frozen_string_literal: true

module ClaudeCodeSoFancy
  class FeatureNeeds
    SAY_NEEDED = "needs the say program on your PATH"
    THEMES_NEEDED = "needs tint.light_theme and tint.dark_theme to be set"
    USAGE_FILE_NEEDED = "needs usage_file.path to be set"

    def initialize(programs:, tint:, usage_file:)
      @programs = programs
      @tint = tint
      @usage_file = usage_file
    end

    def missing(feature)
      case feature
      when :voice then SAY_NEEDED unless @programs.available?("say")
      when :tint then THEMES_NEEDED unless @tint.themes?
      when :usage_file then USAGE_FILE_NEEDED unless @usage_file
      end
    end
  end
end
