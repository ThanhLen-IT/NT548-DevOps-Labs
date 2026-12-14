# syntax=docker/dockerfile:1
# Giai đoạn 1: cài dependency production từ package-lock.json
FROM node:24-alpine AS deps
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci --omit=dev --no-audit --no-fund

# Giai đoạn 2: image chạy, chỉ chứa mã nguồn và node_modules production
FROM node:24-alpine
ARG APP_VERSION=dev
ENV NODE_ENV=production \
    PORT=3001 \
    APP_VERSION=${APP_VERSION}
# Ứng dụng chỉ cần lệnh node: bỏ npm/yarn/corepack của image nền để giảm lỗ hổng Trivy báo
RUN rm -rf /usr/local/lib/node_modules /opt/yarn-* \
    /usr/local/bin/npm /usr/local/bin/npx /usr/local/bin/corepack /usr/local/bin/yarn /usr/local/bin/yarnpkg
WORKDIR /app
COPY --from=deps /app/node_modules ./node_modules
COPY package.json ./
COPY src ./src
# Mã nguồn thuộc root (chỉ đọc), tiến trình chạy bằng user không phải root
USER node
EXPOSE 3001
HEALTHCHECK --interval=15s --timeout=3s --start-period=10s --retries=3 \
  CMD wget -qO- "http://127.0.0.1:${PORT}/health" > /dev/null || exit 1
CMD ["node", "src/server.js"]
