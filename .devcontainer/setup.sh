#!/usr/bin/env bash
set -euo pipefail

cd /workspaces/SoY-town

echo "Получаем игровые ресурсы..."
git lfs install --local
git lfs pull

echo "Устанавливаем зависимости SoY Town..."
corepack enable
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
config.host = name && domain
  ? `https://${name}-8090.${domain}/`
  : 'http://localhost:8090/';
config.db = 'mongodb://mongodb:27017/soy_town';
config.secret = crypto.randomBytes(64).toString('base64');
config.token = crypto.randomBytes(64).toString('base64');
config.sw = false;
config.noindex = true;
fs.writeFileSync('config.json', JSON.stringify(config, null, 2) + '\n');
NODE

printf 'MOCK_LOGIN=true\n' > .env
echo "Настройка завершена."
