# frozen_string_literal: true

module ClaudeCodeSoFancy
  class PathLookup < Data.define(:directories)
    def self.from_env(env)
      new(env["PATH"].to_s.split(File::PATH_SEPARATOR).reject(&:empty?).map { |entry| Pathname(entry) })
    end

    def available?(program)
      directories.any? do |directory|
        candidate = directory.join(program)
        candidate.file? && candidate.executable?
      end
    end
  end
end
