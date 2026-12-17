# syntax=docker/dockerfile:1
# TravelerAPI: багатоетапна збірка. Версія Node збігається з тією, на якій знято baseline (лаб 2).
ARG NODE_VERSION=26

# --- Етап 1: залежності (кешується, поки не змінились package*.json) ---
FROM node:${NODE_VERSION}-alpine AS deps
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci --omit=dev && npm cache clean --force

# --- Етап 2: фінальний образ ---
FROM node:${NODE_VERSION}-alpine AS runtime
ENV NODE_ENV=production \
    PORT=4567
WORKDIR /app
COPY --from=deps /app/node_modules ./node_modules
COPY package.json ./
COPY src ./src
# Не root: користувач node (uid 1000) є у стандартному образі
USER node
EXPOSE 4567
HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
  CMD wget -qO- http://127.0.0.1:4567/health > /dev/null || exit 1
CMD ["node", "src/server.js"]
