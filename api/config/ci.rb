# Run using bin/ci (from api/). The same checks as .github/workflows/ci.yml,
# minus the Docker image build.

CI.run do
  step "Setup", "bin/setup --skip-server"

  step "Style: Ruby", "bin/rubocop"
  step "Security: Brakeman code analysis", "bin/brakeman --quiet --no-pager --exit-on-warn --exit-on-error"
  step "Tests: RSpec", "bundle exec rspec"

  step "App: install", "npm --prefix ../mobile ci"
  step "App: typecheck", "cd ../mobile && npx tsc --noEmit"
  step "App: lint", "npm --prefix ../mobile run lint"
  step "App: tests", "cd ../mobile && npx jest"
  step "Design tokens are up to date", "node ../scripts/build-tokens.mjs --check"
  step "Site texts are up to date", "node ../scripts/build-locales.mjs --check"
end
