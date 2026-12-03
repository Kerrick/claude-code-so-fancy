# frozen_string_literal: true

require_relative "claude_code_so_fancy/version"
require_relative "claude_code_so_fancy/palette"
require_relative "claude_code_so_fancy/session"

# Top-level namespace for claude_code_so_fancy.
# A Claude Code status line, session titles, and spoken alerts that tell your sessions apart.
module ClaudeCodeSoFancy
  # Raised when a domain invariant is violated.
  class Error < StandardError
  end
end
