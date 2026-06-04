.PHONY: init brain-update brain-update-pick help

init:
	@bash scripts/init.sh

# ─────────────────────────────────────────────────────────────────────────────
# make brain-update       — auto-picks latest session
# make brain-update-pick  — lets you choose from recent sessions
# ─────────────────────────────────────────────────────────────────────────────
brain-update:
	@bash scripts/update-brain.sh

brain-update-pick:
	@bash scripts/update-brain.sh --pick

# ─────────────────────────────────────────────────────────────────────────────
help:
	@echo ""
	@echo "  make init              — first-time setup: writes conf, creates vault files,"
	@echo "                           patches prompt files"
	@echo "  make brain-update      — end-of-session: reads last /summarize output,"
	@echo "                           shows diff, writes to vault on confirmation"
	@echo "  make brain-update-pick — same but lets you pick which session to read"
	@echo ""
