# Security Policy

## Supported versions

Only the latest release of this gem gets security fixes: fixes ship as a new version rather than being backported.

## Reporting a vulnerability

Please report vulnerabilities privately through
[GitHub's private vulnerability reporting](https://github.com/jmalcic/minitest-subjective/security/advisories/new), not
in a public issue or pull request.

Expect an acknowledgement within a week. Once a fix is released, it's disclosed in
a [GitHub Security Advisory](https://github.com/jmalcic/minitest-subjective/security/advisories), with a CVE where
appropriate and credit to the reporter unless you prefer to remain anonymous.

## Scope

Minitest::Subjective runs as part of your test suite, with the same access as your tests. It trusts your project's code,
its dependencies, and the options and environment variables you run it with, so being able to change those isn't a
vulnerability in itself.

Ways for untrusted actors to get around the release process below are in scope. This would involve getting commits onto
`main`, or publishing a gem, without maintainer approval.

Report vulnerabilities in Minitest, Rails or Zeitwerk to those projects.

## Releases

- Gems are only published from `main`, by GitHub Actions using
  [trusted publishing](https://guides.rubygems.org/trusted-publishing/), after the tests pass. Publishing requires
  maintainer approval.
- The GitHub Actions used by the workflows are locked to specific versions.
- Workflows on pull requests can only read the repository.
- The release trusts every gem in the reviewed `Gemfile.lock`.
- Release tags can't be moved or deleted.
