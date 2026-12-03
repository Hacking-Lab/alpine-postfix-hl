#!/bin/bash

set -euo pipefail

image=${IMAGE:-alpine-postfix-hl-smoke}
container=${CONTAINER:-alpine-postfix-hl-smoke}

cleanup() {
  docker rm -f "$container" >/dev/null 2>&1 || true
}

docker build -t "$image" .

docker run -d \
  --name "$container" \
  -e maildomain=example.test \
  -e smtp_user=alice:change-me-alice,no-reply:change-me-no-reply \
  "$image" >/dev/null
trap cleanup EXIT

for ((attempt=0; attempt<60; attempt++)); do
  listeners=$(docker exec "$container" netstat -ltn) || break
  if [[ $listeners == *":25 "* && $listeners == *":587 "* && $listeners == *"127.0.0.1:12301 "* ]]; then
    break
  fi
  sleep 1
done

docker logs "$container"

docker exec "$container" sh -ec '
  netstat -ltn | grep -q ":25 "
  netstat -ltn | grep -q ":587 "
  netstat -ltn | grep -q "127.0.0.1:12301 "
  test -f /etc/postfix/sasl/smtpd.conf
  test ! -f /tmp/passwd
  postconf -n | grep -q "^myhostname = example.test$"
  postconf -n | grep -q "^smtpd_sasl_auth_enable = yes$"
  test "$(grep -c "^jupiter._domainkey.example.test " /etc/opendkim/KeyTable)" -eq 1
  test "$(grep -c "^*@example.test " /etc/opendkim/SigningTable)" -eq 1
'

echo "Smoke test passed."
