# frozen_string_literal: true

# A made-up ps for ClaudeCodeSoFancy::ProcessTable. It answers each selection
# from a fixed listing, as ps would, and remembers what it was asked.
class ProcessListing
  attr_reader :asked

  def self.table(listing) = ClaudeCodeSoFancy::ProcessTable.new(new(listing))

  def initialize(listing)
    @lines = listing.lines
    @asked = []
  end

  def call(option, value)
    @asked << [option, value]
    column = { "-p" => 0, "-t" => 2 }.fetch(option)
    @lines.select { |line| line.split[column] == value }.join
  end
end
