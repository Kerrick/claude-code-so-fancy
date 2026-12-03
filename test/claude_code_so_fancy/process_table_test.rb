# frozen_string_literal: true

require_relative "../test_helper"

# Tests ClaudeCodeSoFancy::ProcessTable against made-up process listings.
class ProcessTableTest < Minitest::Test
  LISTING = <<~PS
    1     0 ??       /sbin/launchd
    100   1 ??       /Applications/Some App/Terminal
    200 100 ttys001  -zsh
    300 200 ttys001  /Users/someone/.local/bin/claude
    400 300 ttys001  /bin/sh
    500 400 ttys001  ruby
    600   1 ??       /opt/bin/claude
    700 600 ??       ruby
    800 200 ttys002  /usr/bin/vim
  PS

  def table = ClaudeCodeSoFancy::ProcessTable.new(LISTING)

  def test_finds_claude_code_above_a_process
    assert_equal 300, table.claude_above(500)
  end

  def test_finds_claude_code_when_it_is_the_process_itself
    assert_equal 300, table.claude_above(300)
  end

  def test_finds_nothing_when_no_ancestor_is_claude_code
    assert_nil table.claude_above(800)
  end

  def test_finds_nothing_above_an_unknown_process
    assert_nil table.claude_above(999)
  end

  def test_stops_at_a_loop_of_parents
    looped = ClaudeCodeSoFancy::ProcessTable.new("1 2 ?? a\n2 1 ?? b\n")

    assert_nil looped.claude_above(1)
  end

  def test_pane_is_the_terminal
    assert_equal "ttys001", table.pane(300)
  end

  def test_pane_is_the_process_when_it_has_no_terminal
    assert_equal "pid 600", table.pane(600)
  end

  def test_linux_marks_a_missing_terminal_with_one_question_mark
    linux = ClaudeCodeSoFancy::ProcessTable.new("7 1 ? claude\n")

    assert_equal "pid 7", linux.pane(7)
  end

  def test_tty_is_the_terminal
    assert_equal "ttys001", table.tty(300)
  end

  def test_tty_is_nil_for_an_unknown_process
    assert_nil table.tty(999)
  end

  def test_skips_lines_that_lack_a_parent_or_a_terminal
    short = ClaudeCodeSoFancy::ProcessTable.new("5\n6 1\n7 1 ttys9\n")

    assert_equal [false, false, true], [5, 6, 7].map { |pid| short.known?(pid) }
  end

  def test_tty_is_nil_when_the_process_has_no_terminal
    assert_nil table.tty(600)
  end

  def test_claude_runs_in_a_terminal_pane
    assert table.claude_in?("ttys001")
  end

  def test_claude_runs_in_a_pane_that_is_a_process
    assert table.claude_in?("pid 600")
  end

  def test_claude_does_not_run_in_a_pane_without_it
    refute table.claude_in?("ttys002")
  end

  def test_claude_does_not_run_in_an_unknown_pane
    refute table.claude_in?("ttys099")
  end

  def test_a_command_may_contain_spaces
    spaced = ClaudeCodeSoFancy::ProcessTable.new("9 1 ttys003 /Users/a b/claude\n")

    assert_equal 9, spaced.claude_above(9)
  end

  def test_a_program_merely_containing_the_name_is_not_claude_code
    other = ClaudeCodeSoFancy::ProcessTable.new("9 1 ttys003 /usr/bin/claude-helper\n")

    assert_nil other.claude_above(9)
  end

  def test_ignores_blank_lines
    blank = ClaudeCodeSoFancy::ProcessTable.new("\n  \n9 1 ttys003 claude\n")

    assert_equal 9, blank.claude_above(9)
  end

  def test_snapshot_lists_the_running_processes
    listing = "#{Process.pid} 1 ttys042 claude\n"
    snapshot = ClaudeCodeSoFancy::ProcessTable.snapshot([RbConfig.ruby, "-e", "print ARGV[0]", listing])

    assert_equal "ttys042", snapshot.pane(Process.pid)
  end

  def test_snapshot_reads_the_system_process_list_by_default
    snapshot = ClaudeCodeSoFancy::ProcessTable.snapshot

    assert snapshot.known?(Process.pid)
  end
end
