# frozen_string_literal: true

module ClaudeCodeSoFancy
  TintSettings = Data.define(:strength, :light_theme, :dark_theme)

  class TintSettings
    def themes?
      !light_theme.nil? && !dark_theme.nil?
    end
  end
end
