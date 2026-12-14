'use strict';

const { createApp, SERVICE_NAME } = require('./app');

const port = Number(process.env.PORT) || 3001;
const version = process.env.APP_VERSION || 'dev';
const apiKey = process.env.INTERNAL_API_KEY || '';

const server = createApp({ version, apiKey }).listen(port, () => {
  console.log(`${SERVICE_NAME} ${version} listening on port ${port}`);
});

// Kubernetes gửi SIGTERM khi thay Pod; đóng server để rollout không cắt request đang xử lý.
const shutdown = () => server.close(() => process.exit(0));
process.on('SIGTERM', shutdown);
process.on('SIGINT', shutdown);
