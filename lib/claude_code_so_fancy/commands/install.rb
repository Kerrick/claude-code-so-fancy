# frozen_string_literal: true

require "optparse"
require_relative "../installer"
require_relative "../settings_file"

module ClaudeCodeSoFancy
  module Commands
    class Install
      def initialize(world, file: SettingsFile.new(SettingsFile.locate(world.env, world.folders.home)))
        @world = world
        @file = file
        @executable = world.program
      end

      def call(arguments)
        options = { dry_run: false, replace_status_line: false, help: false }
        parse_and_run(arguments, options, option_parser(options))
      end

      private def parse_and_run(arguments, options, parser)
        rest = parser.parse(arguments)
        return mistake("unexpected argument: #{rest.first}", parser) unless rest.empty?
        return help(parser) if options.fetch(:help)

        install(options)
      rescue OptionParser::ParseError => error
        mistake(error.message, parser)
      end

      private def install(options)
        installer = Installer.new(executable: @executable, replace_status_line: options.fetch(:replace_status_line))
        result = installer.call(@file.read)
        return refuse(result.problems.map { |problem| "#{@file.path}: #{problem}" }) unless result.problems.empty?

        save(result, dry_run: options.fetch(:dry_run))
      rescue SettingsFile::Unreadable => error
        refuse([error.message])
      end

      private def save(result, dry_run:)
        @file.write(result.settings) unless dry_run || result.changes.empty?
        @world.stdout.puts(result.changes.empty? ? ["Nothing to change."] : result.changes)
        0
      rescue SystemCallError => error
        refuse(["#{@file.path} could not be written: #{error.message}"])
      end

      private def refuse(lines)
        @world.stderr.puts([*lines, "Nothing was changed."])
        1
      end

      private def mistake(message, parser)
        @world.stderr.puts("claude_code_so_fancy install: #{message}", parser.help)
        2
      end

      private def help(parser)
        @world.stdout.puts(parser.help)
        0
      end

      private def option_parser(options)
        OptionParser.new do |parser|
          parser.banner = "Usage: claude_code_so_fancy install [options]"
          parser.on("--dry-run", "Say what would change, and write nothing") { options[:dry_run] = true }
          parser.on("--replace-status-line", "Replace a status line that isn't this gem's") do
            options[:replace_status_line] = true
          end
          parser.on("-h", "--help", "Print this message") { options[:help] = true }
        end
      end
    end
  end
end
