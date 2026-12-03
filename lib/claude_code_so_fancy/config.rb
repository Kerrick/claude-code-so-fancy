# frozen_string_literal: true

require_relative "config_reader"
require_relative "feature_needs"

module ClaudeCodeSoFancy
  Config = Data.define(:folders, :features, :voice, :tint, :usage_file, :problems)

  class Config
    def self.load(folders, programs:)
      parse(folders.config_file.read, folders:, programs:)
    rescue Errno::ENOENT
      parse("", folders:, programs:)
    rescue SystemCallError => error
      defaults = parse("", folders:, programs:)
      unreadable = ConfigProblem.new(file: folders.config_file.to_s, key: nil,
        message: "could not be read: #{error.message}")
      defaults.with(problems: [unreadable, *defaults.problems])
    end

    def self.parse(text, folders:, programs:)
      reader = ConfigReader.new(file: folders.config_file.to_s, home: folders.home)
      top = reader.document(text)
      switches = reader.switches(top["features"])
      voice = reader.voice(top["voice"])
      tint = reader.tint(top["tint"])
      usage_file = reader.usage_file(top["usage_file"])
      features = features(switches, FeatureNeeds.new(programs:, tint:, usage_file:), reader)
      new(folders:, features:, voice:, tint:, usage_file:, problems: reader.problems)
    end

    def self.features(switches, needs, reader)
      enabled = switches.to_h do |feature, on|
        reason = needs.missing(feature)
        reader.report("features.#{feature}", reason) if on && reason
        [feature, on && reason.nil?]
      end
      Features.new(status_line: enabled.fetch(:status_line), titles: enabled.fetch(:titles),
        voice: enabled.fetch(:voice), tint: enabled.fetch(:tint), usage_file: enabled.fetch(:usage_file))
    end

    private_class_method :features
  end
end
