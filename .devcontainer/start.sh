#!/usr/bin/env bash
set -Eeuo pipefail

cd /workspaces/SoY-town

LOG_FILE=/tmp/soy-town.log
PID_FILE=/tmp/soy-town.pid

echo "Проверяю SoY Town..."

if curl -fsS --max-time 2 http://127.0.0.1:8090/ >/dev/null 2>&1; then
  echo "SoY Town уже отвечает на порту 8090."
  exit 0
fi

if ps -ef | grep -E '[g]ulp dev|[s]erver/server.js' >/dev/null; then
  echo "Процесс игры уже запущен. Проверяю его..."
else
  echo "Автоматически запускаю сборку и сервер SoY Town..."
  nohup bash -lc 'cd /workspaces/SoY-town && yarn dev' >"$LOG_FILE" 2>&1 </dev/null &
  echo $! > "$PID_FILE"
fi

for i in $(seq 1 90); do
  if curl -fsS --max-time 2 http://127.0.0.1:8090/ >/dev/null 2>&1; then
    echo "SoY Town запущен! Открой вкладку «Порты» и порт 8090."
    exit 0
  fi
  sleep 2
done

echo "Пока порт 8090 не отвечает. Последние строки журнала:"
tail -n 100 "$LOG_FILE" 2>/dev/null || true
exit 1
