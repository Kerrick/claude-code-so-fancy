# frozen_string_literal: true

module ClaudeCodeSoFancy
  # The machine's processes, looked up as a caller asks about them.
  class ProcessTable
    # One row of the listing. A nil +tty+ means the process has no terminal.
    Row = Data.define(:parent, :tty, :command)

    LISTING_COMMAND = ["/bin/ps", "-o", "pid=,ppid=,tty=,comm="].freeze
    NO_TERMINAL = ["??", "?"].freeze
    PROCESS_PANE = /\Apid (\d+)\z/
    TERMINAL_PANE = %r{\A\w[\w/]*\z}
    private_constant :Row, :LISTING_COMMAND, :NO_TERMINAL, :PROCESS_PANE, :TERMINAL_PANE

    # Each question asks ps about one pid or one terminal. On macOS, ps takes
    # as long for two pids as for every process, about ten times as long as for
    # one, and given several terminals it lists nothing when one has gone.
    def self.live(command = LISTING_COMMAND)
      new(-> (option, value) { IO.popen([*command, option, value], err: File::NULL, &:read).to_s })
    end

    def initialize(ps)
      @ps = ps
      @rows = {}
      @claude_panes = {}
    end

    def tty(pid) = row(pid)&.tty

    def claude?(pid) = File.basename(row(pid)&.command.to_s) == "claude"

    def claude_above(pid)
      seen = Set.new #: Set[Integer]
      until pid.nil? || claude?(pid)
        return if seen.include?(pid)

        seen << pid
        pid = row(pid)&.parent
      end
      pid
    end

    def pane(pid) = tty(pid) || "pid #{pid}"

    def claude_in?(pane)
      @claude_panes.fetch(pane) do
        @claude_panes[pane] = candidates(pane).any? { |pid| claude?(pid) && pane(pid) == pane }
      end
    end

    private def candidates(pane)
      if (pid = pane[PROCESS_PANE, 1])
        [pid.to_i]
      elsif pane.match?(TERMINAL_PANE)
        list("-t", pane).keys
      else
        []
      end
    end

    private def row(pid)
      @rows.fetch(pid) { @rows[pid] = list("-p", pid.to_s)[pid] }
    end

    private def list(option, value)
      listed = @ps.call(option, value).each_line.filter_map { |line| parse(line) }.to_h
      @rows.merge!(listed)
      listed
    end

    private def parse(line)
      pid, parent, tty, command = line.strip.split(" ", 4)
      return unless tty

      [pid.to_i, Row.new(parent.to_i, NO_TERMINAL.include?(tty) ? nil : tty, command.to_s)]
    end
  end
end
