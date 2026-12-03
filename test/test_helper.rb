# frozen_string_literal: true

# First, before any library code or test can touch a real folder.
require_relative "test_home"

$LOAD_PATH.unshift File.expand_path("../lib", __dir__)
require "claude_code_so_fancy"
require "minitest/autorun"
require_relative "process_listing"
