# frozen_string_literal: true

require "shellwords"

module ClaudeCodeSoFancy
  class Installer
    Result = Data.define(:settings, :changes, :problems)
    HookSpec = Data.define(:event, :matcher, :timeout)

    NOTIFICATIONS = "idle_prompt|permission_prompt|elicitation_dialog|elicitation_url_dialog"
    HOOKS = [
      HookSpec.new("SessionStart", nil, 5),
      HookSpec.new("UserPromptSubmit", nil, 5),
      HookSpec.new("SessionEnd", nil, 2),
      HookSpec.new("Notification", NOTIFICATIONS, 5),
    ].freeze

    def initialize(executable:, replace_status_line:)
      @executable = Shellwords.escape(executable)
      @replace_status_line = replace_status_line
    end

    def call(settings)
      given = settings || {}
      problems = status_line_problems(given) + hooks_problems(given)
      return Result.new(settings: given, changes: [], problems:) unless problems.empty?

      status_line, status_change = status_line(given["statusLine"])
      given.fetch("hooks", {}) => Hash => current_hooks
      hooks, hook_changes = hooks(current_hooks)
      Result.new(settings: given.merge("statusLine" => status_line, "hooks" => hooks),
        changes: [status_change, *hook_changes].compact, problems: [])
    end

    private def status_line_problems(settings)
      current = settings["statusLine"]
      return [] if current.nil? || @replace_status_line || ours(current, "statusline")

      ["statusLine is already set#{named(current)}. Run again with --replace-status-line to replace it."]
    end

    private def named(status_line)
      case status_line
      in Hash if status_line["command"] then " to `#{status_line['command']}`"
      else nil
      end
    end

    private def hooks_problems(settings)
      return [] unless settings.key?("hooks")

      hooks = settings["hooks"]
      return ["hooks isn't an object."] unless hooks.is_a?(Hash)

      hooks.slice(*HOOKS.map(&:event)).reject { |_event, groups| groups.is_a?(Array) }
        .map { |event, _groups| "hooks.#{event} isn't a list." }
    end

    private def status_line(current)
      wanted = { "type" => "command", "command" => "#{@executable} statusline", "refreshInterval" => 5 }
      return [wanted, "statusLine: added"] if current.nil?
      mine = ours(current, "statusline")
      return [wanted, "statusLine: replaced"] unless mine

      updated = mine.merge(wanted)
      [updated, ("statusLine: updated" unless updated == mine)]
    end

    private def hooks(current)
      changes = [] #: Array[String?]
      updated = HOOKS.reduce(current) do |hooks, spec|
        hooks.fetch(spec.event, []) => Array => current_groups
        groups, change = hook_groups(current_groups, spec)
        changes << change
        hooks.merge(spec.event => groups)
      end
      [updated, changes]
    end

    private def hook_groups(groups, spec)
      return [[*groups, new_group(spec)], "hooks.#{spec.event}: added"] unless groups.any? { |group| ours_in?(group) }

      updated = groups.map { |group| update_group(group, spec) }
      [updated, ("hooks.#{spec.event}: updated" unless updated == groups)]
    end

    private def new_group(spec)
      group = { "hooks" => [wanted_hook(spec)] }
      spec.matcher ? { "matcher" => spec.matcher }.merge(group) : group
    end

    private def update_group(group, spec)
      case group
      in Hash if group["hooks"].is_a?(Array)
        group.merge("hooks" => Array(group["hooks"]).map { |hook| update_hook(hook, spec) })
      else group
      end
    end

    private def update_hook(hook, spec)
      mine = ours(hook, "hook")
      mine ? mine.merge(wanted_hook(spec)) : hook
    end

    private def wanted_hook(spec)
      { "type" => "command", "command" => "#{@executable} hook", "timeout" => spec.timeout }
    end

    private def ours_in?(group)
      group.is_a?(Hash) && Array(group["hooks"]).any? { |hook| ours(hook, "hook") }
    end

    private def ours(entry, subcommand)
      case entry
      in Hash if entry["command"].to_s.match?(%r{(?:\A|[/\\])claude_code_so_fancy #{subcommand}\z})
        entry
      else nil
      end
    end
  end
end
