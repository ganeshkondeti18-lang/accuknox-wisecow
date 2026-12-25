#!/usr/bin/env bash
set -u

SRVPORT="${SRVPORT:-4499}"
export PATH="/usr/games:$PATH"

echo "Wisecow listening on port $SRVPORT"

while true
do
    BODY="$(fortune | cowsay)"
    HTML="<html><body><pre>${BODY}</pre></body></html>"
    LENGTH=$(printf '%s' "$HTML" | wc -c)

    printf 'HTTP/1.1 200 OK\r\nContent-Type: text/html; charset=utf-8\r\nContent-Length: %s\r\nConnection: close\r\n\r\n%s' "$LENGTH" "$HTML" |
        nc -l -p "$SRVPORT" -q 1
done
