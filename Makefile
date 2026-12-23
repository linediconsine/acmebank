.PHONY: dev build\:vite reset_testing_user test healthcheck

# Screenshot baselines exist only for macOS.
OS := $(shell uname -s)
SKIP_SCREENSHOTS := $(if $(filter Darwin,$(OS)),,--grep-invert "board snapshot")

test: ## Run all checks: Rails, React, lint, build and Playwright
	@cd backend && { bundle check >/dev/null || bundle install; }
	@cd frontend && { [ -x node_modules/.bin/vite ] || npm ci; } && npx playwright install chromium
	cd backend && bin/rails test
	cd frontend && npm test && npm run lint && npm run build
	cd frontend && npx playwright test $(SKIP_SCREENSHOTS)

healthcheck: ## Clean install, run all tests and compile for production
	@bin/healthcheck

dev: ## Start backend and frontend with hot reload
	@echo "Launching BOTH servers:"
	@echo "  backend  (Rails) on port $${PORT:-3000}"
	@echo "  frontend (Vite)  on http://localhost:5173/games"
	@echo ""
	@echo "Open http://localhost:5173/games in your browser. Press Ctrl-C to stop both."
	@echo ""
	@bin/dev

reset_testing_user: ## Reset the local test accounts to their starting boards
	@cd backend && bin/rails db:prepare db:seed

build\:vite: ## Install frontend dependencies and build the bundle Rails serves
	cd frontend && npm ci && npm run build
