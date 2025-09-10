# Repository Guidelines

## Project Structure & Module Organization
- Ruby on Rails app. Core code in `app/` (models, controllers, views), shared utilities in `lib/`, configs in `config/`.
- Frontend code in `app/javascript/` and `app/assets/`. Images/fonts in `public/`.
- Tests: RSpec in `spec/`, Jest unit tests alongside JS in `app/javascript/`, E2E tests in `cypress/`.

## Build, Test, and Development Commands
- Setup: `bin/setup` (installs gems, JS deps, prepares DB).
- Run dev: `bin/dev` (Rails server + asset build). Alt: `bin/rails s`.
- DB tasks: `bin/rails db:setup`, `db:migrate`, `db:seed`.
- Ruby tests: `bin/rspec` (all) or `bin/rspec spec/models/user_spec.rb`.
- JS tests: `yarn test` or `yarn test:watch`.
- E2E: `yarn e2e` (see `cypress/`).
- Lint/format: `bin/rubocop`, `yarn lint:frontend`, ERB: `bin/erblint --lint-all`.

## Coding Style & Naming Conventions
- Indentation: 2 spaces (Ruby, JS, ERB).
- Ruby: follow `.rubocop.yml`; classes/modules `CamelCase`, methods/vars `snake_case`.
- JS/Preact: ESLint + Prettier (`.eslintrc.js`, `.prettierrc.json`); components `PascalCase.jsx`, utilities `camelCase.js`.
- Views: ERB lint enforced via `.erb-lint.yml`.

## Testing Guidelines
- Frameworks: RSpec (Ruby), Jest (JS), Cypress (E2E). Coverage configured via SimpleCov (`.simplecov`) and JUnit outputs.
- Naming: RSpec files `*_spec.rb` mirroring `app/` paths; Jest tests `*.test.js(x)` or `*.spec.js(x)` near sources.
- Run focused tests locally and ensure green CI. Prefer testing behavior over implementation.

## Commit & Pull Request Guidelines
- Commits: small, descriptive, present tense (e.g., "Fix link in header"). Group related changes only.
- PRs: clear summary, rationale, and scope; link issues; include screenshots for UI changes; list test coverage and manual QA steps.
- Keep diffs minimal; update docs/config as needed. Ensure linters/tests pass locally (`bin/rubocop`, `bin/rspec`, `yarn test`).

## Security & Configuration Tips
- Environment: copy `.env_sample` to `.env` and set required keys. Avoid committing secrets.
- Local stack: see `Procfile.dev`, `docker-compose.yml`, and `Containerfile` for alternatives to run services.
- Before pushing: run `bin/safe-start` if present and verify `bin/check-ruby-version` passes.

