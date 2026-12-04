#!/bin/bash
set -e

cd "$(dirname "$0")"

trap '[ $? -ne 0 ] && docker compose logs --no-color nginx crowdsec | tail -n 80; docker compose down' EXIT

if [[ "$1" == "--no-build" ]]; then
  docker compose up -d --wait
else
  docker compose up -d --build --wait
fi

# ban an ip so the bouncer's LAPI (stream mode) path can be tested
docker compose exec -T crowdsec cscli decisions add --ip 203.0.113.7 --duration 1h --reason "hurl test"
sleep 3 # bouncer UPDATE_FREQUENCY=1s

hurl --test suites/
