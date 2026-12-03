# frozen_string_literal: true

# Stryker (for Ruby) is published only as GitHub releases, not on
# RubyGems.org, so bin/setup installs it beside the bundle rather than the
# Gemfile listing it. Under bundle exec Ruby can't load a gem the bundle
# doesn't list, so the task starts stryker with Bundler's environment
# cleared; stryker run sets up the project's bundle for the tests itself.
desc "Run mutation testing with Stryker (for Ruby); stryker.config.yml holds the options"
task :mutation do
  Bundler.with_unbundled_env do
    unless system("stryker", "--version", out: File::NULL, err: File::NULL)
      abort "stryker isn't installed. Run bin/setup, which installs the latest Stryker (for Ruby) release."
    end
    sh "stryker run"
  end
end
