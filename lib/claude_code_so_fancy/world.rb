# frozen_string_literal: true

require_relative "appearance"
require_relative "config"
require_relative "folders"
require_relative "path_lookup"
require_relative "process_table"
require_relative "terminal"

module ClaudeCodeSoFancy
  # What a command touches outside the program, gathered in one place so that
  # a test can pass in fakes.
  World = Data.define(:stdin, :stdout, :stderr, :env, :clock, :ppid, :program, :folders, :snapshot, :appearance,
    :terminal)

  class World
    def self.live
      new(stdin: $stdin, stdout: $stdout, stderr: $stderr, env: ENV.to_h, clock: -> { Time.now }, ppid: Process.ppid,
        program: File.expand_path($PROGRAM_NAME), folders: Folders.discover, snapshot: -> { ProcessTable.snapshot },
        appearance: -> { Appearance.current }, terminal: Terminal.new)
    end

    def now = clock.call

    def processes = snapshot.call

    def config = Config.load(folders, programs: PathLookup.from_env(env))
  end
end
