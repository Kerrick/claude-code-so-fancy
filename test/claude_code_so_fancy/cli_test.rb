# frozen_string_literal: true

require_relative "../test_helper"
require "stringio"

module ClaudeCodeSoFancy
  # CLI maps a subcommand's name to the command that runs it.
  class CLITest < Minitest::Test
    Ran = Struct.new(:arguments, :world)
    Streams = Struct.new(:stdout, :stderr)

    def setup
      @stdout = StringIO.new
      @stderr = StringIO.new
      @world = Streams.new(@stdout, @stderr)
      @ran = []
    end

    def commands
      {
        "greet" => CLI::Command.new("Say hello", -> (world) { -> (arguments) { (@ran << Ran.new(arguments, world)) && 7 } }),
        "go" => CLI::Command.new("Go", -> (_world) { -> (_arguments) { 0 } }),
      }
    end

    def cli = CLI.new(@world, commands)

    def test_runs_the_named_command_with_the_rest_of_the_arguments_and_returns_its_status
      status = cli.run(["greet", "a", "--b"])

      assert_equal [7, [["a", "--b"]], [@world]], [status, @ran.map(&:arguments), @ran.map(&:world)]
    end

    def test_prints_nothing_when_a_command_runs
      cli.run(["greet"])

      assert_equal ["", ""], [@stdout.string, @stderr.string]
    end

    def test_an_unknown_command_prints_usage_to_stderr_and_returns_2
      status = cli.run(["nope"])

      assert_equal 2, status
      assert_equal "", @stdout.string
      assert_equal "claude_code_so_fancy: unknown command \"nope\"\n#{usage}\n", @stderr.string
    end

    def test_no_command_prints_usage_to_stderr_and_returns_2
      status = cli.run([])

      assert_equal 2, status
      assert_equal "claude_code_so_fancy: no command given\n#{usage}\n", @stderr.string
    end

    def test_help_prints_usage_to_stdout_and_returns_0
      status = cli.run(["--help"])

      assert_equal [0, "#{usage}\n", ""], [status, @stdout.string, @stderr.string]
    end

    def test_the_short_help_flag_works_too
      assert_equal [0, "#{usage}\n"], [cli.run(["-h"]), @stdout.string]
    end

    def test_usage_with_no_commands_lists_none
      status = CLI.new(@world, {}).run(["--help"])

      assert_equal [0, "Usage: claude_code_so_fancy COMMAND [ARGUMENTS]\n\nCommands:\n"], [status, @stdout.string]
    end

    def test_registers_the_statusline_command
      command = CLI::COMMANDS.fetch("statusline")

      assert_match(/status line/, command.summary)
      assert_instance_of Commands::Statusline, command.build.call(@world)
    end

    def test_registers_the_check_command
      command = CLI::COMMANDS.fetch("check")

      assert_match(/configuration/, command.summary)
      assert_instance_of Commands::Check, command.build.call(@world)
    end

    def test_registers_the_hook_command
      command = CLI::COMMANDS.fetch("hook")

      assert_match(/session event/, command.summary)
      assert_instance_of Commands::Hook, command.build.call(@world)
    end

    def test_main_runs_against_the_real_streams
      out, err = capture_io { assert_equal 0, CLI.main(["--help"], commands:) }

      assert_equal ["#{usage}\n", ""], [out, err]
    end

    def usage
      <<~USAGE.chomp
        Usage: claude_code_so_fancy COMMAND [ARGUMENTS]

        Commands:
          greet  Say hello
          go     Go
      USAGE
    end
  end
end
