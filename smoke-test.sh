#!/bin/bash

set -euo pipefail

image=${IMAGE:-alpine-postfix-hl-smoke}
container=${CONTAINER:-alpine-postfix-hl-smoke}

cleanup() {
  docker rm -f "$container" >/dev/null 2>&1 || true
}

cleanup
trap cleanup EXIT

docker build -t "$image" .

docker run -d \
  --name "$container" \
  -e maildomain=example.test \
  -e smtp_user=alice:change-me-alice,no-reply:change-me-no-reply \
  "$image" >/dev/null

sleep 3

docker logs "$container"

docker exec "$container" sh -lc '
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
