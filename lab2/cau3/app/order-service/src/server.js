'use strict';

const { createApp, SERVICE_NAME } = require('./app');
const { createProductClient } = require('./product-client');

const port = Number(process.env.PORT) || 3002;
const version = process.env.APP_VERSION || 'dev';

const productClient = createProductClient({
  baseUrl: process.env.PRODUCT_SERVICE_URL || 'http://localhost:3001',
  apiKey: process.env.INTERNAL_API_KEY || '',
  timeoutMs: Number(process.env.PRODUCT_TIMEOUT_MS) || 2000,
});

const server = createApp({ productClient, version }).listen(port, () => {
  console.log(`${SERVICE_NAME} ${version} listening on port ${port}`);
});

// Kubernetes gửi SIGTERM khi thay Pod; đóng server để rollout không cắt request đang xử lý.
const shutdown = () => server.close(() => process.exit(0));
process.on('SIGTERM', shutdown);
process.on('SIGINT', shutdown);
