# frozen_string_literal: true

require_relative "../test_helper"
require "tmpdir"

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

  def setup
    @ps = ProcessListing.new(LISTING)
  end

  def table = @table ||= ClaudeCodeSoFancy::ProcessTable.new(@ps)

  # A table whose ps prints +listing+ whatever it is asked.
  def printing(listing) = ClaudeCodeSoFancy::ProcessTable.new(-> (_option, _value) { listing })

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
    looped = ProcessListing.table("1 2 ?? a\n2 1 ?? b\n")

    assert_nil looped.claude_above(1)
  end

  def test_asks_only_about_the_process_and_its_ancestors
    table.claude_above(500)

    assert_equal [%w[-p 500], %w[-p 400], %w[-p 300]], @ps.asked
  end

  def test_asks_about_each_process_once
    table.claude_above(500)
    table.tty(300)
    table.pane(400)
    table.claude_above(999)
    table.tty(999)

    assert_equal [%w[-p 500], %w[-p 400], %w[-p 300], %w[-p 999]], @ps.asked
  end

  def test_pane_is_the_terminal
    assert_equal "ttys001", table.pane(300)
  end

  def test_pane_is_the_process_when_it_has_no_terminal
    assert_equal "pid 600", table.pane(600)
  end

  def test_linux_marks_a_missing_terminal_with_one_question_mark
    linux = ProcessListing.table("7 1 ? claude\n")

    assert_equal "pid 7", linux.pane(7)
  end

  def test_tty_is_the_terminal
    assert_equal "ttys001", table.tty(300)
  end

  def test_tty_is_nil_for_an_unknown_process
    assert_nil table.tty(999)
  end

  def test_skips_lines_that_lack_a_parent_or_a_terminal
    short = printing("5\n6 1\n7 1 ttys9 sh\n")

    assert_equal [nil, nil, "ttys9"], [5, 6, 7].map { |pid| short.tty(pid) }
  end

  def test_a_process_whose_line_lacks_a_terminal_is_unknown
    ps = ProcessListing.new("6 1\n")
    ClaudeCodeSoFancy::ProcessTable.new(ps).claude_above(6)

    assert_equal [%w[-p 6]], ps.asked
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

  def test_a_pane_that_is_a_process_is_not_the_terminal_that_process_runs_in
    refute table.claude_in?("pid 300")
  end

  def test_a_process_pane_needs_claude_code_itself_to_be_that_process
    refute table.claude_in?("pid 700")
  end

  def test_claude_code_in_another_terminal_is_not_in_the_pane
    other = printing("300 1 ttys001 claude\n")

    refute other.claude_in?("ttys002")
  end

  def test_looks_for_claude_code_in_a_terminal_by_listing_the_terminals_processes
    table.claude_in?("ttys001")

    assert_equal [%w[-t ttys001]], @ps.asked
  end

  def test_looks_for_claude_code_in_a_pane_that_is_a_process_by_its_pid
    table.claude_in?("pid 600")

    assert_equal [%w[-p 600]], @ps.asked
  end

  def test_asks_about_each_pane_once
    2.times { table.claude_in?("ttys002") }
    table.claude_in?("pid 600")
    table.tty(600)

    assert_equal [%w[-t ttys002], %w[-p 600]], @ps.asked
  end

  def test_remembers_the_processes_it_saw_in_a_terminal
    table.claude_in?("ttys001")
    table.claude_above(500)

    assert_equal [%w[-t ttys001]], @ps.asked
  end

  def test_asks_nothing_about_a_pane_that_is_neither_a_terminal_nor_a_process
    panes = ["", "-ax", "xpid 600", "pid 6x", "pid -1", " ttys001", "ttys001 ", "ttys 001", "pid 600 ", "/dev/ttys001"]

    assert_equal [false] * panes.size, panes.map { |pane| table.claude_in?(pane) }
    assert_empty @ps.asked
  end

  def test_a_terminal_may_have_a_folder_in_its_name
    linux = ProcessListing.table("9 1 pts/3 claude\n")

    assert linux.claude_in?("pts/3")
  end

  def test_a_command_may_contain_spaces
    spaced = ProcessListing.table("9 1 ttys003 /Users/a b/claude\n")

    assert_equal 9, spaced.claude_above(9)
  end

  def test_a_program_merely_containing_the_name_is_not_claude_code
    other = ProcessListing.table("9 1 ttys003 /usr/bin/claude-helper\n")

    assert_nil other.claude_above(9)
  end

  def test_ignores_blank_lines
    blank = printing("\n  \n9 1 ttys003 claude\n")

    assert_equal 9, blank.claude_above(9)
  end

  def test_live_adds_the_selection_to_the_command
    script = "print ARGV == ['-p', '#{Process.pid}'] ? '#{Process.pid} 1 ttys042 claude' : ''"
    live = ClaudeCodeSoFancy::ProcessTable.live([RbConfig.ruby, "-e", script, "--"])

    assert_equal "ttys042", live.pane(Process.pid)
  end

  # The one test that asks the system's ps: about a process it starts under
  # the name claude, and about the pane that process runs in.
  def test_live_finds_claude_code_with_the_systems_ps
    Dir.mktmpdir do |dir|
      claude = File.join(dir, "claude")
      File.symlink(File.realpath(RbConfig.ruby), claude)
      pid = Process.spawn(claude, "-e", "sleep 30")
      begin
        live = ClaudeCodeSoFancy::ProcessTable.live

        assert_equal [pid, true], [live.claude_above(pid), live.claude_in?(live.pane(pid))]
      ensure
        Process.kill(:KILL, pid)
        Process.wait(pid)
      end
    end
  end
end
