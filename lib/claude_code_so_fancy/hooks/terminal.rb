# frozen_string_literal: true

module ClaudeCodeSoFancy
  module Hooks
    class Terminal
      DEVICE_NAME = %r{\A[A-Za-z0-9]+(?:/\d+)?\z}

      attr_reader :devices

      def initialize(devices)
        @devices = devices
      end

      def write(tty, text)
        return unless DEVICE_NAME.match?(tty)

        File.open(devices.join(tty), File::WRONLY | File::APPEND) { |device| device.write(text) }
      end
    end
  end
end
