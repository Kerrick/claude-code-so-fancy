# frozen_string_literal: true

require_relative "claude_code_so_fancy/version"
require_relative "claude_code_so_fancy/palette"
require_relative "claude_code_so_fancy/session"
require_relative "claude_code_so_fancy/process_table"
require_relative "claude_code_so_fancy/folders"
require_relative "claude_code_so_fancy/path_lookup"
require_relative "claude_code_so_fancy/status_line"
require_relative "claude_code_so_fancy/session_registry"
require_relative "claude_code_so_fancy/config"
require_relative "claude_code_so_fancy/usage_file"
require_relative "claude_code_so_fancy/world"
require_relative "claude_code_so_fancy/cli"

# Top-level namespace for claude_code_so_fancy.
# A Claude Code status line, session titles, and spoken alerts that tell your sessions apart.
module ClaudeCodeSoFancy
  # Raised when a domain invariant is violated.
  class Error < StandardError
  end
end
