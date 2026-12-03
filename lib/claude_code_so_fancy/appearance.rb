# frozen_string_literal: true

module ClaudeCodeSoFancy
  # Whether the system shows light or dark windows.
  Appearance = Data.define(:dark)

  class Appearance
    COMMAND = ["/usr/bin/defaults", "read", "-g", "AppleInterfaceStyle"].freeze

    def self.current(platform: RUBY_PLATFORM, command: COMMAND)
      new(dark: platform.include?("darwin") && dark_style?(command))
    end

    # The command fails in light mode, where macOS has no style to read, and
    # where it isn't installed, so a failure reads as light.
    def self.dark_style?(command)
      IO.popen(command, err: File::NULL, &:read).to_s.strip == "Dark"
    rescue SystemCallError
      false
    end

    def dark? = dark
  end
end
