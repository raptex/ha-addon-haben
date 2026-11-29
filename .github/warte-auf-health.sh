#!/bin/sh
# Wartet bis zu 5 Minuten, bis Haben unter /api/health gesund meldet
for _ in $(seq 60); do
  if curl -fsS http://localhost:3000/api/health; then exit 0; fi
  sleep 5
done
echo "Haben wurde nicht gesund" >&2
exit 1
