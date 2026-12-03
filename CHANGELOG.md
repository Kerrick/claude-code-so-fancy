# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added

- The `claude_code_so_fancy statusline` command prints a status line for Claude Code to show. It has the time, the session's place, the allowances and context used with a gauge for each, the time until the prompt cache goes cold, and the first letter of the model's name. Each open session gets a different color, which a session keeps when you restart Claude Code in the same terminal. The command prints nothing when `features.status_line` is `false`.
- The `claude_code_so_fancy check` command prints each problem with the configuration file on a separate line, and exits 1 when there are any. While the configuration has a problem, the status line shows `⚠` after the model's initial.
- When `features.usage_file` is `true`, the status line also writes its figures to the file at `usage_file.path`, as one line of JSON with the keys `time`, `week`, `five_hour`, `context`, and `session`, so that an agent can read them before it starts new work.
- `claude_code_so_fancy install` adds the status line and the hooks to the user settings of Claude Code, in `settings.json` under `CLAUDE_CONFIG_DIR` or else `~/.claude`. It prints a line for each entry it adds, updates, or replaces, and `Nothing to change.` when everything is in place. Run it again after you move or reinstall the gem, and it points the entries at the path it runs from. It leaves every other setting and hook as it was, and leaves the file alone if the file is not a JSON object. `--dry-run` prints the changes and writes nothing. A `statusLine` that is not the gem's stays, and the command exits with 1, unless you pass `--replace-status-line`.
- The `claude_code_so_fancy hook` command, which Claude Code runs on a session's events, titles each session after its place. When a session starts, and each time you send a message, the session's title (what `/rename` sets, and what the terminal shows) becomes its place, such as `setdef/runbook`. When a session in another terminal shares the place, the title adds this session's color, as in `setdef/runbook · green`. A title you gave the session with `/rename` or `--name` stays. Set `features.titles` to `false` to turn this off.
- When Claude Code would send a desktop notification because you seem to be away, the `hook` command also says which session it is, with the same name its title gets: "Claude is done in setdef runbook." when the session has finished, and "Claude needs you in setdef runbook." when it waits for a permission or for an MCP server. Slashes, underscores, hyphens, and case changes become spaces, so `RatatuiRuby` is said as "Ratatui Ruby", while acronyms such as `HTTP` and `URLs` stay whole. Under `voice.colors` in the configuration file, give each color a voice by its name, such as `green`. Under `voice.days`, give a voice to a day of the year, which takes over every color's voice on that day. The alert speaks whether or not the session's tab is focused, and needs the `say` program on your `PATH`. Set `features.voice` to `false` to turn it off.
