# Contributing to Minitest::Subjective

Thanks for your interest in improving Minitest::Subjective! Bug reports, feature requests and pull requests are all
welcome.

## Reporting bugs and requesting features

Open an issue using one of the [issue forms](https://github.com/jmalcic/minitest-subjective/issues/new/choose). For bugs
in the coverage reported, a small class and its test are often the most useful things to include.

If files are reported as "Not measured!", check [the README](README.md#files-that-arent-measured) first, as this is
expected for some files.

**Please don't report security vulnerabilities in public issues or pull requests.** See [SECURITY.md](SECURITY.md)
for how to report them privately.

## Setting up

You need Ruby 3.4 or later. Then:

```bash
bin/setup                 # bundle install
bundle exec rake          # tests + RuboCop
bundle exec rake test     # tests only
bundle exec rubocop       # lint only
N=/pattern/ bundle exec rake test   # run tests matching a name
bin/console               # an interactive prompt with the gem loaded
```

Test names have their spaces replaced with underscores, so use those in the pattern.

CI also runs the tests against older versions of Rails and Minitest. To do this yourself, use a separate lockfile, which
Git ignores:

```bash
export BUNDLE_LOCKFILE=Gemfile.rails.lock RAILS_VERSION='~> 7.1.0' MINITEST_VERSION='~> 5.0'
bundle install
bundle exec rake test
```

Delete `Gemfile.rails.lock` before switching to another combination, and unset the variables when you're done.

## Making changes

- Add or update tests for your change. They use Minitest with the `test '...' do` style from `test/test_helper.rb`, and
  the files in `test/` mirror those in `lib/`.
- If your change affects when coverage starts or how files are loaded, think about how it behaves with and without Rails
  and Zeitwerk. `test/integration/rails_test.rb` runs the tests of a small Rails app to check this.
- Fix RuboCop offences rather than disabling cops.
- Update the README if you change user-facing behaviour.
- Write commit messages with a short imperative subject describing the change, e.g. "Start coverage before project code
  is loaded", with the reasoning in the body if it isn't obvious.

## Pull requests

Open pull requests against `main`. You don't need to open an issue first, but for larger changes it can help to
describe what you're planning early in a feature request, to reach a consensus on the approach.

CI runs the tests and RuboCop on several versions of Ruby, and the tests on several versions of Rails and Minitest.
These all need to pass before a pull request is merged.

Changes to the release tasks in `rakelib/`, the `Rakefile` and the workflows in `.github/` are welcome but get a closer
review, because these files ensure the security and correctness of the release process.

## Versions and releases

Don't change the version in your pull request. That change will be handled separately by the maintainer.

## Expectations of contributors

- Understand the changes you propose. You're responsible for every change you submit, however you wrote it, so be ready
  to explain it and make sure you've checked that it works.
- Keep pull requests focused on one change, without unrelated edits, but don't split related changes across several
  pull requests unnecessarily. If in doubt, ask ahead.
- Engage in good faith: assume the same of others, respond to review, and be patient with maintainers.
- Follow the [code of conduct](CODE_OF_CONDUCT.md) in issues, pull requests and anywhere else you interact with the
  project.

## License

By contributing, you agree that your contributions are licensed under the project's [MIT License](LICENSE.txt).
