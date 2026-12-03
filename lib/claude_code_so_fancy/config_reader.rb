# frozen_string_literal: true

require "date"
require "yaml"
require_relative "config_problem"
require_relative "config_section"
require_relative "features"
require_relative "tint_settings"
require_relative "voice_settings"

module ClaudeCodeSoFancy
  class ConfigReader
    DEFAULT_SWITCHES = { status_line: true, titles: true, voice: true, tint: false, usage_file: false }.freeze
    DEFAULT_STRENGTH = 0.03
    DAY_PROBLEM = "must be a mapping of a month, a day of that month, and a voice"
    # A leap year, so that February 29 is a day a person can name.
    LEAP_YEAR = 2000

    attr_reader :problems

    def initialize(file:, home:)
      @file = file
      @home = home
      @problems = []
    end

    def document(text)
      section(parse(text), nil, %w[features voice tint usage_file])
    end

    def switches(value)
      section = section(value, "features", DEFAULT_SWITCHES.keys.map(&:to_s))
      DEFAULT_SWITCHES.to_h { |feature, default| [feature, section.boolean(feature.to_s, default)] }
    end

    def voice(value)
      section = section(value, "voice", %w[colors days])
      VoiceSettings.new(colors: colors(section["colors"]), days: days(section["days"]))
    end

    def tint(value)
      section = section(value, "tint", %w[strength light_theme dark_theme])
      TintSettings.new(strength: section.fraction("strength", DEFAULT_STRENGTH),
        light_theme: section.file_path("light_theme"), dark_theme: section.file_path("dark_theme"))
    end

    def usage_file(value)
      section(value, "usage_file", %w[path]).file_path("path")
    end

    def expand(text)
      text.start_with?("~/") ? @home.join(text.delete_prefix("~/")) : Pathname(text)
    end

    def report(key, message)
      @problems << ConfigProblem.new(file: @file, key:, message:)
    end

    private def parse(text)
      # safe_load permits no classes, symbols, or dates unless asked, and none is asked for.
      YAML.safe_load(text, aliases: false, filename: @file)
    rescue Psych::Exception => error
      report(nil, error.message)
      nil
    end

    private def section(value, path, known = nil)
      case value
      when nil then ConfigSection.new({}, path, self)
      when Hash then ConfigSection.new(known_entries(value, path, known), path, self)
      else
        report(path, "must be a mapping")
        ConfigSection.new({}, path, self)
      end
    end

    private def known_entries(hash, path, known)
      kept = {} #: Hash[String, Object?]
      hash.each do |key, value|
        if key.is_a?(String) && (known.nil? || known.include?(key))
          kept[key] = value
        else
          report(path, "has an unknown key #{key.inspect}")
        end
      end
      kept
    end

    private def colors(value)
      section = section(value, "voice.colors")
      section.keys.filter_map { |color| (voice = section.string(color)) && [color, voice] }.to_h
    end

    private def days(value)
      case value
      when nil then []
      when Array then value.each_with_index.filter_map { |entry, index| day(entry, "voice.days[#{index}]") }
      else
        report("voice.days", "must be a list")
        []
      end
    end

    private def day(entry, path)
      fields = entry.is_a?(Hash) ? section(entry, path, %w[month day voice]) : section(nil, path)
      month, day, voice = fields["month"], fields["day"], fields["voice"]
      if month.is_a?(Integer) && day.is_a?(Integer) && voice.is_a?(String) && real_day?(month, day) && !voice.empty?
        return DayVoice.new(month:, day:, voice:)
      end

      report(path, DAY_PROBLEM)
      nil
    end

    private def real_day?(month, day)
      month.positive? && day.positive? && Date.valid_date?(LEAP_YEAR, month, day)
    end
  end
end
