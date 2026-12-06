#!/usr/bin/env bash
set -Eeuo pipefail

cd /workspaces/SoY-town

# A Codespace can be resumed even if its first setup was interrupted.
# Make sure the ignored local config exists before Gulp tries to load it.
if [ ! -f config.json ]; then
  echo "Создаю config.json из шаблона..."
  cp config-template.json config.json
fi

# Refresh Codespaces-specific HTTP/WebSocket addresses on every resume.
node <<'NODE'
const fs = require('fs');
const crypto = require('crypto');
const config = JSON.parse(fs.readFileSync('config.json', 'utf8'));
const name = process.env.CODESPACE_NAME;
const domain = process.env.GITHUB_CODESPACES_PORT_FORWARDING_DOMAIN;

config.title = 'SoY Town';
config.assetsPath = 'assets-source';
config.db = 'mongodb://mongodb:27017/soy_town';
config.sw = false;
config.noindex = true;

if (name && domain) {
  config.host = `https://${name}-8090.${domain}/`;
  config.wdsUrl = `https://${name}-8091.${domain}`;
  config.proxy = 1;
  for (const server of config.servers || []) {
    const port = server.wsPort || (server.port + 2000);
    server.host = `https://${name}-${port}.${domain}/`;
  }
} else {
  config.host = 'http://localhost:8090/';
  config.wdsUrl = 'http://localhost:8091';
  config.proxy = false;
}

if (!config.secret || config.secret.length < 32) {
  config.secret = crypto.randomBytes(64).toString('base64');
}
if (!config.token || config.token.length < 32) {
  config.token = crypto.randomBytes(64).toString('base64');
}
fs.writeFileSync('config.json', JSON.stringify(config, null, 2) + '\n');
NODE

# Mock accounts are only for this private development Codespace.
if grep -q '^MOCK_LOGIN=' .env 2>/dev/null; then
  sed -i 's/^MOCK_LOGIN=.*/MOCK_LOGIN=true/' .env
else
  printf 'MOCK_LOGIN=true\n' >> .env
fi

SERVER_LOG=/tmp/soy-town.log
SERVER_PID=/tmp/soy-town.pid
WEBPACK_LOG=/tmp/soy-town-webpack.log
WEBPACK_PID=/tmp/soy-town-webpack.pid

echo "Проверяю SoY Town..."

if ! curl -fsS --max-time 2 http://127.0.0.1:8090/ >/dev/null 2>&1; then
  echo "Запускаю игровой сервер и подготовку файлов..."
  nohup bash -lc 'cd /workspaces/SoY-town && yarn dev' >"$SERVER_LOG" 2>&1 </dev/null &
  echo $! > "$SERVER_PID"
fi

echo "Жду готовности игрового сервера..."
for i in $(seq 1 90); do
  if curl -fsS --max-time 2 http://127.0.0.1:8090/ >/dev/null 2>&1; then
    break
  fi
  if [ "$i" -eq 90 ]; then
    echo "Игровой сервер не ответил. Последние строки журнала:"
    tail -n 100 "$SERVER_LOG" 2>/dev/null || true
    exit 1
  fi
  sleep 2
done

# The HTML page loads its Angular bundles from wdsUrl (port 8091).
# Starting only the game server leaves the page shell without the actual game.
if ! curl -fsS --max-time 3 http://127.0.0.1:8091/assets/scripts/vendor.js >/dev/null 2>&1; then
  echo "Запускаю сборщик игровых файлов (Webpack)..."
  nohup bash -lc 'cd /workspaces/SoY-town && yarn wds' >"$WEBPACK_LOG" 2>&1 </dev/null &
  echo $! > "$WEBPACK_PID"
fi

echo "Жду сборки интерфейса и игровых файлов..."
for i in $(seq 1 120); do
  if curl -fsS --max-time 3 http://127.0.0.1:8091/assets/scripts/vendor.js >/dev/null 2>&1; then
    echo "SoY Town готов! Игровой сервер и файлы интерфейса отвечают."
    echo "Открой вкладку «Порты» и порт 8090."
    exit 0
  fi
  if [ "$i" -eq 120 ]; then
    echo "Webpack пока не собрал игровые файлы. Последние строки журнала:"
    tail -n 100 "$WEBPACK_LOG" 2>/dev/null || true
    exit 1
  fi
  sleep 2
done
