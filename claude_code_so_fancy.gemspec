# frozen_string_literal: true

require_relative "lib/claude_code_so_fancy/version"

Gem::Specification.new do |spec|
  spec.name = "claude_code_so_fancy"
  spec.version = ClaudeCodeSoFancy::VERSION
  spec.authors = ["Kerrick Long"]
  spec.email = ["me@kerricklong.com"]
  spec.summary = "A Claude Code status line, session titles, and spoken alerts that tell your sessions apart."
  spec.description = spec.summary
  spec.license = "MIT"

  spec.required_ruby_version = ">= 4.0"

  spec.files = Dir["lib/**/*.rb", "sig/**/*.rbs", "exe/*", "README.md", "CHANGELOG.md", "AGENTS.md"]
  spec.bindir = "exe"
  spec.executables = ["claude_code_so_fancy"]
  spec.require_paths = ["lib"]

  spec.add_dependency "etcetera", "~> 0.12"
end
