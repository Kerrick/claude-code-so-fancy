# frozen_string_literal: true

require "fileutils"
require "tmpdir"
require_relative "../../test_helper"

module ClaudeCodeSoFancy
  module Hooks
    # Git asks the real git program, in a temporary repository.
    class GitTest < Minitest::Test
      # A person's own git settings, such as a rewrite of URLs, change what
      # `git remote get-url` prints, so the tests run without them.
      GIT_SETTINGS = %w[GIT_CONFIG_GLOBAL GIT_CONFIG_SYSTEM].freeze

      def setup
        @dir = Dir.mktmpdir
        @saved = GIT_SETTINGS.to_h { |name| [name, ENV.fetch(name, nil)] }
        GIT_SETTINGS.each { |name| ENV[name] = File::NULL }
      end

      def teardown
        @saved.each { |name, value| ENV[name] = value }
        FileUtils.remove_entry(@dir)
      end

      def git(*) = system("git", "-C", @dir, *, out: File::NULL, err: File::NULL, exception: true)

      def test_reads_the_url_of_the_origin_remote
        git("init", "-q")
        git("remote", "add", "origin", "https://example.com/setdef/runbook.git")

        assert_equal "https://example.com/setdef/runbook.git", Git.new.origin_url(@dir)
      end

      def test_reads_no_url_for_a_repository_without_an_origin
        git("init", "-q")

        assert_equal "", Git.new.origin_url(@dir)
      end

      def test_reads_no_url_for_a_folder_that_is_not_a_repository
        assert_equal "", Git.new.origin_url(File.join(@dir, "missing"))
      end

      def test_reads_no_url_when_the_program_is_missing
        assert_equal "", Git.new(program: File.join(@dir, "no-git")).origin_url(@dir)
      end

      def test_keeps_a_remote_that_is_a_local_path_as_given
        git("init", "-q")
        git("remote", "add", "origin", "/srv/repos/runbook.git")

        assert_equal "/srv/repos/runbook.git", Git.new.origin_url(@dir)
      end
    end
  end
end
