# AGENTS.md

Guidance for coding agents working on Minitest::Subjective. See `README.md` for what the gem does from a user's point
of view, and `CONTRIBUTING.md` for setup, commands and what's expected of pull requests, which apply to agents too.

## What this is

A Minitest plugin that reports coverage for each test's own subject, rather than for everything the test touches. For
each subject file it reports `c0 + (c2 - c1)`: coverage just after loading, plus what was added while its tests ran.

`CaseInquirer` finds the subject from the name of the test class: `FooTest` or `TestFoo` tests `Foo`, in the same
namespace. The subject's file is wherever Ruby says that constant was defined.

## How it works

1. Coverage starts before project code is loaded, because Ruby can't measure files that are already loaded.
   - With Rails, `railtie.rb` starts it before the main autoloader is set up.
   - Otherwise, `setup.rb` starts it straight away, or if the project depends on Zeitwerk, `zeitwerk.rb` starts it when
     a loader for the project's source directories is set up.
2. Minitest loads `subjective_plugin.rb`, which defines the options. If enabled, it hooks into Zeitwerk to record
   coverage as files are autoloaded, prepends the extensions, and adds the reporter.
3. `TestExtensions#run` records load coverage (`c0`, in `load_results`) if there isn't any yet, and a baseline before
   each test (`c1`, in `baselines`).
4. `ResultExtensions` attaches the load coverage and the difference from the baseline (`c2 - c1`) to each
   `Minitest::Result`.
5. `Reporter` adds up the results for each subject, then prints them and optionally writes a SimpleCov-format resultset.

Things to be careful with:

- Minitest can load the plugin in any project that has the gem installed, so when it isn't enabled it must do nothing
  beyond defining its options. Only require `activation.rb` at the top of the plugin; the rest is required in
  `plugin_subjective_init`.
- Coverage data has to stay on `Minitest::Result`, because that's what parallel test processes send back to the
  reporter.
- `nil` from `FileResult#covered?` means "Not measured!", which is different from `false` ("Coverage missing!").
- Both Minitest 5 and 6, and Rails 7.1 and later, are supported. Rails and Zeitwerk are optional, so don't add them as
  runtime dependencies or assume they're loaded.

## Layout

```
lib/minitest/subjective_plugin.rb         Minitest plugin: options and initialisation
lib/minitest/subjective.rb                Main entry point: configuration, and recording of coverage
lib/minitest/subjective/setup.rb          What users without Rails require at the top of their test helper
lib/minitest/subjective/activation.rb     Whether it's enabled: --subjective or MINITEST_SUBJECTIVE
lib/minitest/subjective/railtie.rb        Starts coverage in Rails apps
lib/minitest/subjective/zeitwerk.rb       Starts coverage when a project's Zeitwerk loader is set up
lib/minitest/subjective/project.rb        Works out whether the project depends on a gem
lib/minitest/subjective/case_inquirer.rb  Finds the subject of a test class
lib/minitest/subjective/file_result.rb    Coverage for a file, with + and -
lib/minitest/subjective/file_result/      Line, branch and method statistics, and their formatting and serialisation
lib/minitest/subjective/formatter.rb      Renders a FileResult for the terminal
lib/minitest/subjective/resultset_formatter.rb   Renders a FileResult for the resultset
lib/minitest/subjective/reporter.rb       Collects and reports results
rakelib/                                  The release_source task, which checks whether a version has been released
test/                                     Mirrors lib/, plus test/tasks/ for rakelib/ and test/integration/ for Rails
```

## Code style

- RuboCop with `rubocop-minitest`, `rubocop-performance` and `rubocop-rake`, new cops enabled, single-quoted strings.
  Fix offences instead of disabling cops or adding exclusions. If a class gets too long, split it up.
- `# frozen_string_literal: true` at the top of every Ruby file.
- Use endless methods for simple one-liners. If the body is a call with arguments, put them in parentheses, because
  CodeQL can't parse it otherwise.
- Use `it` in short blocks, and anonymous argument forwarding (`*`, `&`, `...`) where it fits.
- Prefer `Pathname` (`join`, `glob`, `mkpath`, `write`) to `File` and `FileUtils`.
- Use classes, or a `Struct` for simple values, for things with state, and modules for behaviour mixed into them.
  `Formatting` and `Serialization` modules are nested inside the statistics class that includes them.
- `+` and `-` on results and statistics return new objects, or `self` if there's nothing to add or subtract.
- Changes to other libraries' classes are `*Extension(s)` modules which are prepended, not monkey patches.
- Mark internal classes and modules `# :nodoc:`. Put the reasoning for a change in the commit message rather than in
  comments. A short comment on a genuinely non-obvious line is fine.

## Tests

- Minitest only. Test files `require 'test_helper'`, and tests of `rakelib/` also require the file they test.
- Classes subclass `Minitest::Test` and use the declarative DSL from `test_helper.rb`: `test 'does something' do`,
  `setup do`, `teardown do`. No `def test_*`, no `Minitest::Spec`/`describe`/`it`, and no custom base test class.
- Nest test classes in the same modules and classes as their subject.
- Split long test classes into nested modules instead of disabling `Metrics` cops. ActiveSupport isn't loaded, so these
  include `Declarative` rather than using `ActiveSupport::Concern`:

  ```ruby
  class ReporterTest < Minitest::Test
    module Unmeasured
      module Tests
        include Declarative

        test '...' do
        end
      end
    end

    include Unmeasured::Tests
  end
  ```

  Name the outer module after the topic, not the class under test.
- Restore any `ENV` or `Minitest::Subjective` settings you change in `teardown` or an `ensure`.
- Don't start or stop coverage in the test process. Stub `Subjective.coverage`, or run a subprocess as `setup_test.rb`
  and `rails_test.rb` do.

## Commits, pull requests and releases

- Commit messages have a short imperative subject describing the change, with no type prefix, e.g. "Start coverage
  before project code is loaded". Put the reasoning in the body if it isn't obvious.
- Commits are authored by the configured Git user. Coding agents add only a `Co-Authored-By` trailer, with no other
  trailers such as session links.
- Work on a branch and open a PR against `main`. Don't push to `main` directly.
- Don't change `VERSION` unless the maintainer asks, and don't run `rake release`. Pushing a version that isn't on
  RubyGems yet to `main` starts a release.
- If you run `bundle` locally, check that `Gemfile.lock` still has its `bundler (x.y.z) sha256=...` line under
  `CHECKSUMS`. Restore it before committing if it's gone.
- Workflows use least-privilege `permissions` and `persist-credentials: false` on checkout. Keep that for new ones.
- Actions are locked in `.github/workflows/actions.lock`. After adding a workflow or changing its `uses:`, run
  `gh actions-lock` (from `gh extension install github/gh-actions-lock`) and commit the result. Don't edit the lockfile
  by hand.
