#!/usr/bin/env bash
set -euo pipefail

cd /workspaces/SoY-town

if ! curl -fsS --max-time 2 http://127.0.0.1:8090/ >/dev/null 2>&1; then
  echo "Запускаю SoY Town..."
  nohup bash -lc 'cd /workspaces/SoY-town && yarn dev' >/tmp/soy-town.log 2>&1 </dev/null &
fi

for i in $(seq 1 180); do
  if curl -fsS --max-time 2 http://127.0.0.1:8090/ >/dev/null 2>&1; then
    echo "SoY Town запущен. Открой вкладку PORTS и ссылку порта 8090."
    exit 0
  fi
  sleep 2
done

echo "Игра пока не ответила. Последние строки журнала:"
tail -n 80 /tmp/soy-town.log || true
exit 1
