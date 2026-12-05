FROM node:24-bookworm

RUN apt-get update && apt-get install -y --no-install-recommends \
    git-lfs curl ca-certificates \
    build-essential python3 pkg-config \
    libcairo2-dev libpango1.0-dev libjpeg-dev libgif-dev librsvg2-dev \
    && rm -rf /var/lib/apt/lists/*

RUN corepack enable && corepack prepare yarn@4.12.0 --activate

USER node
