# Security policy

## Report a vulnerability privately

Report a vulnerability in claude-code-so-fancy through GitHub's private vulnerability reporting, never on the repository's [Discussions](https://github.com/Kerrick/claude-code-so-fancy/discussions), in an email thread, or anywhere else others can read it:

1. Open [the repository's Security tab](https://github.com/Kerrick/claude-code-so-fancy/security) and choose **Report a vulnerability**, or go straight to [a new private advisory](https://github.com/Kerrick/claude-code-so-fancy/security/advisories/new).
2. Fill in the form. Only the project's maintainers can see what you send.

If you aren't sure that a problem is a vulnerability, report it privately anyway.

## What to include

- The claude-code-so-fancy version, from `gem list claude_code_so_fancy`, or the commit you're on, from `git rev-parse HEAD`.
- Your system: its operating system and version, `ruby -v`, `claude --version`, and your terminal.
- How to reproduce the problem: the hook or status line command that misbehaved, the input Claude Code gave it, and your configuration file, with any secrets and private names removed, and what happened.

## Which versions get fixes

Only the latest release gets fixes. It makes no promise that an earlier release gets a fix. A fix ships in a new release, so install [the latest release](https://github.com/Kerrick/claude-code-so-fancy/releases/latest).
