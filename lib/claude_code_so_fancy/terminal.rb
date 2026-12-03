# frozen_string_literal: true

module ClaudeCodeSoFancy
  # The terminals on the machine, which a program writes to by their device files.
  class Terminal
    NAME = %r{\A[A-Za-z0-9]+(?:/\d+)?\z}
    private_constant :NAME

    attr_reader :devices

    def initialize(devices = Pathname("/dev"))
      @devices = devices
    end

    def write(tty, text)
      raise ArgumentError, "not a terminal name" unless NAME.match?(tty)

      File.open(@devices.join(tty), File::WRONLY | File::APPEND) { |device| device.write(text) }
    end
  end
end
