# frozen_string_literal: true

require_relative "../test_helper"
require "open3"
require "rbconfig"

module ClaudeCodeSoFancy
  # Session reads what Claude Code passes a status line, whatever its shape.
  class SessionTest < Minitest::Test
    # The status line reads sessions every second and never a remote's URL,
    # so loading Session leaves the URI library out until a URL needs it. A
    # process of its own shows what loading Session loads.
    def test_loads_the_uri_library_only_to_read_a_remotes_url
      script = <<~RUBY
        require "claude_code_so_fancy/session"
        before = defined?(URI).inspect
        place = ClaudeCodeSoFancy::Session.in_directory("/work/app", "https://github.com/setdef/runbook.git").place
        print before, " ", place
      RUBY
      out, status = Open3.capture2(TestHome.child_environment, RbConfig.ruby, "-I", File.expand_path("../../lib", __dir__),
        "-e", script)

      assert_equal ["nil setdef/runbook", 0], [out, status.exitstatus]
    end

    def test_places_a_session_by_its_repository_owner_and_name
      session = Session.new("workspace" => { "repo" => { "owner" => "setdef", "name" => "runbook" } })

      assert_equal "setdef/runbook", session.place
    end

    def test_places_a_session_in_a_repository_without_a_name_by_its_directory
      session = Session.new("workspace" => { "current_dir" => "/work/app", "repo" => { "owner" => "setdef" } })

      assert_equal "app", session.place
    end

    def test_places_a_session_in_a_repository_without_an_owner_by_its_directory
      session = Session.new("workspace" => { "current_dir" => "/work/app", "repo" => { "name" => "runbook" } })

      assert_equal "app", session.place
    end

    def test_places_a_session_with_no_repository_by_its_directory_name
      session = Session.new("workspace" => { "current_dir" => "/work/app" })

      assert_equal "app", session.place
    end

    def test_places_a_session_whose_repository_is_not_a_hash_by_its_directory
      session = Session.new("workspace" => { "current_dir" => "/work/app", "repo" => "setdef/runbook" })

      assert_equal "app", session.place
    end

    def test_ignores_an_owner_or_name_that_is_not_text
      session = Session.new("workspace" => { "current_dir" => "/work/app", "repo" => { "owner" => 1, "name" => 2 } })

      assert_equal "app", session.place
    end

    def test_places_a_session_by_its_root_directory
      assert_equal "/", Session.new({}).place
    end

    def test_works_in_the_workspace_directory
      session = Session.new("workspace" => { "current_dir" => "/work/app" }, "cwd" => "/elsewhere")

      assert_equal "/work/app", session.directory
    end

    def test_works_in_the_cwd_when_the_workspace_has_no_directory
      assert_equal "/elsewhere", Session.new("cwd" => "/elsewhere").directory
    end

    def test_works_in_the_cwd_when_the_workspace_is_not_a_hash
      assert_equal "/elsewhere", Session.new("workspace" => "x", "cwd" => "/elsewhere").directory
    end

    def test_works_in_the_root_directory_when_none_is_given
      assert_equal "/", Session.new({}).directory
    end

    def test_works_in_the_root_directory_when_the_directory_is_empty
      assert_equal "/", Session.new("cwd" => "").directory
    end

    def test_works_in_the_root_directory_when_the_directory_is_not_text
      assert_equal "/", Session.new("cwd" => 5).directory
    end

    def test_reads_anything_but_an_object_as_an_empty_object
      [nil, [1], 7, "text"].each do |data|
        session = Session.new(data)

        assert_equal ["/", nil, nil, nil], [session.place, session.id, session.week, session.model_initial]
      end
    end

    def test_takes_the_session_id
      assert_equal "abc-123", Session.new("session_id" => "abc-123").id
    end

    def test_has_no_session_id_without_a_string
      assert_nil Session.new({}).id
      assert_nil Session.new("session_id" => 7).id
    end

    def test_takes_the_model_initial_in_capitals
      assert_equal "O", Session.new("model" => { "display_name" => "opus 5" }).model_initial
    end

    def test_has_no_model_initial_without_a_name
      assert_nil Session.new({}).model_initial
      assert_nil Session.new("model" => { "display_name" => "" }).model_initial
      assert_nil Session.new("model" => { "display_name" => 7 }).model_initial
    end

    def test_lists_when_the_allowances_start_over
      session = Session.new("rate_limits" => {
"five_hour" => { "resets_at" => 1_000 },
"seven_day" => { "resets_at" => 2_000 },
})

      assert_equal({ five_hour: Time.at(1_000), week: Time.at(2_000) }, session.resets)
    end

    def test_lists_only_the_resets_it_knows
      session = Session.new("rate_limits" => {
"seven_day" => { "resets_at" => 2_000 },
"five_hour" => { "resets_at" => "soon" },
})

      assert_equal({ week: Time.at(2_000) }, session.resets)
    end

    def test_lists_no_resets_without_limits
      assert_empty Session.new({}).resets
    end

    def test_reads_the_used_percentages
      session = Session.new("rate_limits" => {
"five_hour" => { "used_percentage" => 12.5 },
"seven_day" => { "used_percentage" => 40 },
},
        "context_window" => { "used_percentage" => 7 })

      assert_equal [12.5, 40, 7], [session.five_hour, session.week, session.context]
    end

    def test_reads_no_percentage_that_is_missing_or_not_a_number
      session = Session.new("rate_limits" => { "five_hour" => { "used_percentage" => "12" } },
        "context_window" => [])

      assert_equal [nil, nil, nil], [session.five_hour, session.week, session.context]
    end

    def test_reads_a_five_minute_cache
      session = Session.new("prompt_cache" => { "caching_observed" => true, "ttl" => "5m", "expires_at" => 500 })

      assert_equal Session::Cache.new(lifetime: 300, expires: Time.at(500)), session.cache
    end

    def test_reads_a_one_hour_cache
      session = Session.new("prompt_cache" => { "caching_observed" => true, "ttl" => "1h", "expires_at" => 500 })

      assert_equal 3_600, session.cache.lifetime
    end

    def test_reads_a_cache_with_no_expiry
      session = Session.new("prompt_cache" => { "caching_observed" => true, "ttl" => "5m" })

      assert_equal Session::Cache.new(lifetime: 300, expires: nil), session.cache
    end

    def test_reads_a_cache_whose_expiry_is_not_a_number_as_having_none
      session = Session.new("prompt_cache" => { "caching_observed" => true, "ttl" => "5m", "expires_at" => "x" })

      assert_nil session.cache.expires
    end

    def test_reads_no_cache_that_was_not_observed
      assert_nil Session.new("prompt_cache" => { "caching_observed" => false, "ttl" => "5m" }).cache
      assert_nil Session.new("prompt_cache" => { "ttl" => "5m" }).cache
      assert_nil Session.new({}).cache
    end

    def test_reads_no_cache_with_an_unknown_lifetime
      assert_nil Session.new("prompt_cache" => { "caching_observed" => true, "ttl" => "2d" }).cache
      assert_nil Session.new("prompt_cache" => { "caching_observed" => true }).cache
    end

    def test_places_a_directory_by_the_owner_and_name_in_an_ssh_remote
      assert_equal "setdef/runbook", Session.in_directory("/work/app", "git@github.com:setdef/runbook.git").place
    end

    def test_places_a_directory_by_the_owner_and_name_in_an_https_remote
      assert_equal "setdef/runbook", Session.in_directory("/work/app", "https://github.com/setdef/runbook.git").place
    end

    def test_places_a_directory_by_a_remote_that_has_credentials_and_no_suffix
      remote = "https://user:token@github.com/setdef/runbook"

      assert_equal "setdef/runbook", Session.in_directory("/work/app", remote).place
    end

    def test_places_a_directory_by_an_ssh_url_remote_with_a_port
      remote = "ssh://git@example.com:2222/setdef/runbook.git"

      assert_equal "setdef/runbook", Session.in_directory("/work/app", remote).place
    end

    def test_places_a_directory_by_the_whole_group_in_a_nested_remote
      remote = "git@gitlab.com:group/sub/team/runbook.git"

      assert_equal "group/sub/team/runbook", Session.in_directory("/work/app", remote).place
    end

    def test_places_a_directory_by_the_whole_group_in_a_nested_https_remote
      remote = "https://gitlab.com/group/sub/runbook.git"

      assert_equal "group/sub/runbook", Session.in_directory("/work/app", remote).place
    end

    def test_places_a_directory_with_no_remote_by_its_last_segment
      assert_equal "app", Session.in_directory("/work/app", "").place
    end

    def test_places_a_directory_whose_remote_has_no_owner_by_its_last_segment
      assert_equal "app", Session.in_directory("/work/app", "runbook.git").place
    end

    def test_places_a_directory_whose_remote_is_not_a_valid_url_by_its_last_segment
      assert_equal "app", Session.in_directory("/work/app", "ssh://bad host/setdef/runbook.git").place
    end

    def test_keeps_the_directory_it_was_given
      assert_equal "/work/app", Session.in_directory("/work/app", "").directory
    end
  end
end
