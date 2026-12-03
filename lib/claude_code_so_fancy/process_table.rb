# frozen_string_literal: true

module ClaudeCodeSoFancy
  # The machine's processes at one moment, enough to find Claude Code itself.
  class ProcessTable
    # One row of the listing. A nil +tty+ means the process has no terminal.
    Row = Data.define(:parent, :tty, :command)

    LISTING_COMMAND = ["/bin/ps", "-axo", "pid=,ppid=,tty=,comm="].freeze
    NO_TERMINAL = ["??", "?"].freeze
    private_constant :Row, :LISTING_COMMAND, :NO_TERMINAL

    def self.snapshot(command = LISTING_COMMAND)
      new(IO.popen(command, err: File::NULL, &:read).to_s)
    end

    def initialize(listing)
      @rows = listing.each_line.filter_map { |line| parse(line) }.to_h
      @claude_panes = @rows.keys.select { |pid| claude?(pid) }.to_set { |pid| pane(pid) }
    end

    def known?(pid) = @rows.key?(pid)

    def tty(pid) = @rows[pid]&.tty

    def claude?(pid) = File.basename(@rows[pid]&.command.to_s) == "claude"

    def claude_above(pid)
      seen = Set.new #: Set[Integer]
      until pid.nil? || claude?(pid)
        return if seen.include?(pid)

        seen << pid
        pid = @rows[pid]&.parent
      end
      pid
    end

    def pane(pid) = tty(pid) || "pid #{pid}"

    def claude_in?(pane) = @claude_panes.include?(pane)

    private def parse(line)
      pid, parent, tty, command = line.strip.split(" ", 4)
      return unless tty

      [pid.to_i, Row.new(parent.to_i, NO_TERMINAL.include?(tty) ? nil : tty, command.to_s)]
    end
  end
end
