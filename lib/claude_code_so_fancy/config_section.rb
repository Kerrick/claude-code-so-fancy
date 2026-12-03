# frozen_string_literal: true

module ClaudeCodeSoFancy
  class ConfigSection
    def initialize(entries, path, reader)
      @entries = entries
      @path = path
      @reader = reader
    end

    def [](key)
      @entries[key]
    end

    def keys
      @entries.keys
    end

    def boolean(key, default)
      case (value = self[key])
      when nil then default
      when true, false then value
      else invalid(key, "must be true or false", default)
      end
    end

    def string(key)
      case (value = self[key])
      when nil then nil
      when String then value.empty? ? invalid(key, "must be a non-empty string", nil) : value
      else invalid(key, "must be a non-empty string", nil)
      end
    end

    def file_path(key)
      text = string(key)
      @reader.expand(text) if text
    end

    def fraction(key, default)
      case (value = self[key])
      when nil then default
      when Integer, Float then (0..1).cover?(value) ? value.to_f : invalid(key, "must be a number from 0 to 1", default)
      else invalid(key, "must be a number from 0 to 1", default)
      end
    end

    private def invalid(key, message, fallback)
      @reader.report("#{@path}.#{key}", message)
      fallback
    end
  end
end
