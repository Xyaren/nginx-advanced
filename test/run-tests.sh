#!/bin/bash
set -e

cd "$(dirname "$0")"

# Collapsible log groups on GitHub Actions, plain headers elsewhere.
# Groups can't be nested, so a new group closes the previous one.
in_group=false
group() {
  end_group
  if [[ "$GITHUB_ACTIONS" == "true" ]]; then
    echo "::group::$1"
    in_group=true
  else
    echo "==> $1"
  fi
}
end_group() {
  if [[ "$in_group" == "true" ]]; then
    echo "::endgroup::"
    in_group=false
  fi
}

# nginx [warn]..[emerg] log lines not listed in expected-nginx-errors.txt
unexpected_nginx_errors() {
  docker compose logs --no-color --no-log-prefix nginx 2>/dev/null \
    | grep -E '\[(warn|error|crit|alert|emerg)\]' \
    | grep -vEf <(grep -vE '^(#|$)' expected-nginx-errors.txt) || true
}

cleanup() {
  local status=$?
  end_group
  if [[ $status -ne 0 ]]; then
    echo "Tests failed (exit $status)"
    if [[ "$GITHUB_ACTIONS" == "true" ]]; then
      echo "::error::Tests failed (exit $status), see logs below"
      # surface the nginx errors (e.g. startup failures) in the job summary
      unexpected_nginx_errors | head -n 5 | while IFS= read -r line; do
        echo "::error title=nginx::$line"
      done
    fi
    # separate groups: crowdsec is verbose and would hide the nginx log
    group "nginx status + log"
    docker compose ps -a nginx
    docker compose logs --no-color --no-log-prefix nginx
    group "crowdsec log (last 100 lines)"
    docker compose logs --no-color --no-log-prefix --tail 100 crowdsec
  fi
  group "Stop stack"
  docker compose down
  end_group
}
trap cleanup EXIT

group "Start stack"
if [[ "$1" == "--no-build" ]]; then
  docker compose up -d --wait
else
  docker compose up -d --build --wait
fi

group "Add CrowdSec test decision"
# ban an ip so the bouncer's LAPI (stream mode) path can be tested
docker compose exec -T crowdsec cscli decisions add --ip 203.0.113.7 --duration 1h --reason "hurl test"
sleep 3 # bouncer UPDATE_FREQUENCY=1s

# hurl output is not grouped, so results stay visible
end_group
echo "==> Run hurl tests"
hurl --test suites/

group "Check nginx error log"
# fail on unexpected warnings/errors, e.g. lua failures that don't change the http response
unexpected=$(unexpected_nginx_errors)
if [[ -n "$unexpected" ]]; then
  [[ "$GITHUB_ACTIONS" == "true" ]] && echo "::error::Unexpected entries in nginx error log"
  echo "Unexpected entries in nginx error log:"
  echo "$unexpected"
  exit 1
fi
echo "nginx error log clean"
