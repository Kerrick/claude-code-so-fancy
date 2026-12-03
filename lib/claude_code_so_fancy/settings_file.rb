# frozen_string_literal: true

require "json"
require "securerandom"
require_relative "error"
require "fileutils"

module ClaudeCodeSoFancy
  class SettingsFile
    Unreadable = Class.new(Error)

    OWNER_ONLY = 0o600

    def self.locate(env, home)
      folder = env["CLAUDE_CONFIG_DIR"].to_s
      (folder.empty? ? home.join(".claude") : Pathname(folder)).join("settings.json")
    end

    attr_reader :path

    def initialize(path)
      @path = path
    end

    def read
      parse(path.read)
    rescue Errno::ENOENT
      nil
    rescue SystemCallError => error
      raise Unreadable, "#{path} could not be read: #{error.message}"
    end

    def write(settings)
      target = path.exist? ? path.realpath : path
      mode = target.exist? ? target.stat.mode & 0o7777 : OWNER_ONLY
      FileUtils.mkdir_p(target.dirname)
      replace(target, mode, "#{JSON.pretty_generate(settings)}\n")
    end

    private def replace(target, mode, text)
      temporary = target.dirname.join("#{target.basename}.#{SecureRandom.hex(8)}")
      File.open(temporary, File::WRONLY | File::CREAT | File::EXCL, OWNER_ONLY) { |file| file.write(text) }
      File.chmod(mode, temporary)
      File.rename(temporary, target)
    ensure
      FileUtils.rm_f(temporary)
    end

    private def parse(text)
      data = JSON.parse(text)
      return data if data.is_a?(Hash)

      raise Unreadable, "#{path} isn't a JSON object."
    rescue JSON::ParserError => error
      raise Unreadable, "#{path} isn't valid JSON: #{error.message}"
    end
  end
end
