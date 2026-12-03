# frozen_string_literal: true

require_relative "world"

module ClaudeCodeSoFancy
  # Runs the subcommand that the command line names.
  class CLI
    # A subcommand: what it does, in a line, and how to build it from a World.
    Command = Data.define(:summary, :build)

    # Each subcommand registers on one line here. A command loads only when it
    # runs, so one that Claude Code starts every few seconds pays only for what
    # it uses.
    COMMANDS = {} #: Hash[String, Command]
    COMMANDS.freeze

    def self.main(argv, commands: COMMANDS) = new(World.live, commands).run(argv)

    def initialize(world, commands = COMMANDS)
      @world = world
      @commands = commands
    end

    def run(argv)
      name, *arguments = argv
      return help if ["--help", "-h"].include?(name)

      command = @commands[name]
      return refuse(name) unless command

      command.build.call(@world).call(arguments)
    end

    private def help
      @world.stdout.puts(usage)
      0
    end

    private def refuse(name)
      @world.stderr.puts(name ? "claude_code_so_fancy: unknown command #{name.inspect}" : "claude_code_so_fancy: no command given")
      @world.stderr.puts(usage)
      2
    end

    private def usage
      width = @commands.keys.map(&:length).max.to_i
      lines = @commands.map { |name, command| "  #{name.ljust(width)}  #{command.summary}" }
      ["Usage: claude_code_so_fancy COMMAND [ARGUMENTS]", "", "Commands:", *lines].join("\n")
    end
  end
end
