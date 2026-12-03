# frozen_string_literal: true

require "json"

module ClaudeCodeSoFancy
  # The status line's figures, kept in a file that agents read.
  class UsageFile
    def initialize(path)
      @path = path
    end

    def write(session, now)
      @path.dirname.mkpath
      scratch = Pathname("#{@path}.#{Process.pid}")
      scratch.write("#{JSON.generate(figures(session, now))}\n")
      scratch.rename(@path)
    ensure
      scratch.delete if scratch&.exist?
    end

    private def figures(session, now)
      {
        time: now.strftime("%Y-%m-%dT%H:%M:%S%z"),
        week: session.week,
        five_hour: session.five_hour,
        context: session.context,
        session: session.id,
      }
    end
  end
end
