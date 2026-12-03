# frozen_string_literal: true

module ClaudeCodeSoFancy
  class Session
    CACHE_LIFETIMES = { "5m" => 300, "1h" => 3_600 }.freeze
    RESET_WINDOWS = { five_hour: "five_hour", week: "seven_day" }.freeze

    Cache = Data.define(:lifetime, :expires)

    def self.in_directory(directory, origin)
      *owner, name = remote_path(origin).to_s.delete_suffix(".git").split("/").reject(&:empty?)
      repo = { "owner" => owner.join("/"), "name" => name } unless owner.empty?
      new({ "workspace" => { "current_dir" => directory, "repo" => repo } })
    end

    # Loads the URI library only here, which the status line never reaches,
    # to spare each of its runs about 10 ms of CPU.
    def self.remote_path(origin)
      return origin.split(":", 2).last unless origin.include?("://")

      require "uri"
      URI(origin).path
    rescue URI::InvalidURIError
      nil
    end

    private_class_method :remote_path

    def initialize(data)
      @data = data
    end

    def place
      owner = text("workspace", "repo", "owner")
      name = text("workspace", "repo", "name")
      return "#{owner}/#{name}" if owner && name

      File.basename(directory)
    end

    def directory
      path = text("workspace", "current_dir") || text("cwd")
      (path.nil? || path.empty?) ? "/" : path
    end

    def id = text("session_id")

    def model_initial = text("model", "display_name")&.[](0)&.upcase

    def resets
      RESET_WINDOWS.filter_map { |key, window|
        at = time("rate_limits", window, "resets_at")
        [key, at] if at
      }.to_h
    end

    def cache
      return unless value("prompt_cache", "caching_observed")

      lifetime = CACHE_LIFETIMES[text("prompt_cache", "ttl")] or return
      Cache.new(lifetime:, expires: time("prompt_cache", "expires_at"))
    end

    def five_hour = number("rate_limits", "five_hour", "used_percentage")

    def week = number("rate_limits", "seven_day", "used_percentage")

    def context = number("context_window", "used_percentage")

    private def value(*path)
      # @type var node: json
      node = @data
      path.each { |key| node = node.is_a?(Hash) ? node[key] : nil }
      node
    end

    private def text(*path)
      found = value(*path)
      found if found.is_a?(String)
    end

    private def number(*path)
      found = value(*path)
      found if found.is_a?(Numeric)
    end

    private def time(*path)
      seconds = number(*path)
      Time.at(seconds) if seconds
    end
  end
end
