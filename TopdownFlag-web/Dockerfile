FROM node:24-bookworm-slim
WORKDIR /app
ENV NODE_ENV=production \
    PORT=3001 \
    MAX_ROOMS=2 \
    TOPDOWNFLAG_DB=/app/data/topdownflag.sqlite \
    GODOT_BIN=/opt/godot \
    OUTPOST_PROJECT=/opt/outpost

RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates libfontconfig1 libx11-6 libxcursor1 libxinerama1 libxrandr2 libxi6 \
    libgl1 libasound2 libpulse0 libxkbcommon0 libdbus-1-3 \
    && rm -rf /var/lib/apt/lists/*
COPY package.json package-lock.json ./
RUN npm ci --omit=dev --ignore-scripts --no-audit --no-fund \
    && mkdir -p /app/data && chown node:node /app/data
COPY server.mjs protocol.mjs ./
COPY server ./server
COPY scripts/backup.mjs ./scripts/backup.mjs
COPY dist ./dist
COPY public/game ./public/game
COPY --chmod=755 runtime/godot /opt/godot
COPY runtime/project/ /opt/outpost/
USER node
RUN /opt/godot --headless --version
VOLUME ["/app/data"]
EXPOSE 3001
CMD ["node", "server.mjs"]
