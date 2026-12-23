.PHONY: dev build\:vite

dev: ## Start backend and frontend with hot reload
	@echo "Launching BOTH servers:"
	@echo "  backend  (Rails) on port $${PORT:-3000}"
	@echo "  frontend (Vite)  on http://localhost:5173"
	@echo ""
	@echo "Open http://localhost:5173 in your browser. Press Ctrl-C to stop both."
	@echo ""
	@bin/dev

build\:vite: ## Install frontend dependencies and build the bundle Rails serves
	cd frontend && npm ci && npm run build
