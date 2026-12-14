# Run using bin/ci (from api/). The same checks as .github/workflows/ci.yml,
# minus the Docker image build.

CI.run do
  step "Setup", "bin/setup --skip-server"

  step "Style: Ruby", "bin/rubocop"
  step "Security: Brakeman code analysis", "bin/brakeman --quiet --no-pager --exit-on-warn --exit-on-error"
  step "Tests: RSpec", "bundle exec rspec"

  step "Web: install", "npm --prefix ../web ci"
  step "Web: lint", "npm --prefix ../web run lint"
  step "Web: typecheck and build", "npm --prefix ../web run build"
end
