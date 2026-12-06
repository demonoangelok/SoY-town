#!/usr/bin/env bash
set -Eeuo pipefail

cd /workspaces/SoY-town

# Refresh Codespaces-specific HTTP/WebSocket addresses on every resume.
if [ -f config.json ]; then
  node <<'NODE'
const fs = require('fs');
const crypto = require('crypto');
const config = JSON.parse(fs.readFileSync('config.json', 'utf8'));
const name = process.env.CODESPACE_NAME;
const domain = process.env.GITHUB_CODESPACES_PORT_FORWARDING_DOMAIN;

if (name && domain) {
  config.host = `https://${name}-8090.${domain}/`;
  config.proxy = 1;
  for (const server of config.servers || []) {
    const port = server.wsPort || (server.port + 2000);
    server.host = `https://${name}-${port}.${domain}/`;
  }
} else {
  config.host = 'http://localhost:8090/';
  config.proxy = false;
}
config.assetsPath = 'assets-source';
config.db = 'mongodb://mongodb:27017/soy_town';
config.title = 'SoY Town';
if (!config.secret || config.secret.length < 32) config.secret = crypto.randomBytes(64).toString('base64');
if (!config.token || config.token.length < 32) config.token = crypto.randomBytes(64).toString('base64');
config.sw = false;
config.noindex = true;
fs.writeFileSync('config.json', JSON.stringify(config, null, 2) + '\n');
NODE
fi

LOG_FILE=/tmp/soy-town.log
PID_FILE=/tmp/soy-town.pid

echo "Проверяю SoY Town..."

if curl -fsS --max-time 2 http://127.0.0.1:8090/ >/dev/null 2>&1; then
  echo "SoY Town уже отвечает на порту 8090."
  exit 0
fi

if ps -ef | grep -E '[y]arn dev|[g]ulp dev|[s]erver/server.js' >/dev/null; then
  echo "Нашла старый процесс без ответа на порту. Перезапускаю..."
  ps -ef | grep -E '[y]arn dev|[g]ulp dev|[s]erver/server.js' | awk '{print $2}' | xargs -r kill -TERM || true
  sleep 2
fi

echo "Автоматически запускаю сборку и сервер SoY Town..."
nohup bash -lc 'cd /workspaces/SoY-town && yarn dev' >"$LOG_FILE" 2>&1 </dev/null &
echo $! > "$PID_FILE"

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
