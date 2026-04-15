# claude-mem worker service
# Runs the worker API (port 37777) as a standalone container.
# The plugin/scripts directory contains pre-built CJS bundles — no build step needed.
#
# Build:   docker build -t claude-mem .
# Run:     docker compose up -d   (see docker-compose.yml)

FROM oven/bun:1.2-slim

# Plugin lives at MARKETPLACE_ROOT = $CLAUDE_CONFIG_DIR/plugins/marketplaces/thedotmack
# Setting CLAUDE_CONFIG_DIR here so all internal path resolution works correctly.
ENV CLAUDE_CONFIG_DIR=/app/.claude \
    CLAUDE_MEM_DATA_DIR=/data \
    CLAUDE_MEM_WORKER_HOST=0.0.0.0 \
    CLAUDE_MEM_WORKER_PORT=37777 \
    CLAUDE_MEM_CHROMA_ENABLED=false \
    NODE_ENV=production

# Create directory structure that mirrors the installed plugin layout
# ~/.claude/plugins/marketplaces/thedotmack/  <-- MARKETPLACE_ROOT
#   package.json
#   plugin/
#     scripts/worker-wrapper.cjs
#     scripts/worker-service.cjs
#     ui/viewer.html
#     ...
RUN mkdir -p /app/.claude/plugins/marketplaces/thedotmack /data

WORKDIR /app/.claude/plugins/marketplaces/thedotmack

COPY plugin/package.json ./
COPY plugin/scripts/     ./plugin/scripts/
COPY plugin/ui/          ./plugin/ui/
COPY plugin/skills/      ./plugin/skills/
COPY plugin/modes/       ./plugin/modes/

# Data directory is a named volume (see docker-compose.yml)
VOLUME ["/data"]

EXPOSE 37777

HEALTHCHECK --interval=30s --timeout=10s --start-period=15s --retries=3 \
  CMD bun -e "fetch('http://localhost:${CLAUDE_MEM_WORKER_PORT}/api/health').then(r=>process.exit(r.ok?0:1)).catch(()=>process.exit(1))"

# worker-wrapper.cjs handles SIGTERM/SIGINT and restart requests from the inner process
ENTRYPOINT ["bun", "/app/.claude/plugins/marketplaces/thedotmack/plugin/scripts/worker-wrapper.cjs"]
