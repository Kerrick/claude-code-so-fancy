# frozen_string_literal: true

module ClaudeCodeSoFancy
  class SessionRegistry
    # The color codes the registry hands out, in order, and their names.
    class Colors
      def initialize(codes, names)
        @codes = codes
        @names = names
      end

      def choose(preferred, taken)
        return preferred unless taken.include?(preferred)

        @codes.rotate(@codes.index(preferred).to_i).find { |code| !taken.include?(code) } || preferred
      end

      def name(code) = @names.fetch(code) { code.to_s }

      def named_in?(title) = @names.each_value.any? { |name| title.end_with?(" · #{name}") }
    end
  end
end
