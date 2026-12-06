#!/usr/bin/env bash
set -euo pipefail

cd /workspaces/SoY-town

echo "Получаем игровые ресурсы..."
git lfs install --local
git lfs pull

echo "Устанавливаем зависимости SoY Town..."
corepack prepare yarn@4.12.0 --activate
yarn install --immutable

echo "Готовим локальную базу и настройки..."
cp -n config-template.json config.json
node <<'NODE'
const fs = require('fs');
const crypto = require('crypto');
const config = JSON.parse(fs.readFileSync('config.json', 'utf8'));
const name = process.env.CODESPACE_NAME;
const domain = process.env.GITHUB_CODESPACES_PORT_FORWARDING_DOMAIN;
config.title = 'SoY Town';

if (name && domain) {
  // Codespaces gives each forwarded port its own HTTPS hostname.
  config.host = `https://${name}-8090.${domain}/`;
  config.proxy = 1;

  for (const server of config.servers || []) {
    const wsPort = server.wsPort || (server.port + 2000);
    server.host = `https://${name}-${wsPort}.${domain}/`;
  }
} else {
  config.host = 'http://localhost:8090/';
  config.proxy = false;
}

config.db = 'mongodb://mongodb:27017/soy_town';
config.secret = crypto.randomBytes(64).toString('base64');
config.token = crypto.randomBytes(64).toString('base64');
config.sw = false;
config.noindex = true;
fs.writeFileSync('config.json', JSON.stringify(config, null, 2) + '\n');
NODE

printf 'MOCK_LOGIN=true\n' > .env
echo "Настройка завершена."
