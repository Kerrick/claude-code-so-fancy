# frozen_string_literal: true

module ClaudeCodeSoFancy
  DayVoice = Data.define(:month, :day, :voice)
  VoiceSettings = Data.define(:colors, :days)

  class VoiceSettings
    def voice_for(color, today)
      days.find { |day| day.month == today.month && day.day == today.day }&.voice || colors[color]
    end
  end
end
