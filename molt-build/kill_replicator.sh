#!/bin/bash
# Gracefully stop replicator — SIGTERM first, then SIGKILL after timeout
PIDS=$(ps -ef | grep '[r]eplicator' | awk '{print $2}')
if [[ -n "$PIDS" ]]; then
  kill -15 $PIDS 2>/dev/null
  sleep 3
  # Force kill any survivors
  kill -9 $PIDS 2>/dev/null || true
  echo "✅ Replicator stopped"
else
  echo "ℹ️ No replicator process found"
fi
