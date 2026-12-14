'use strict';

const express = require('express');
const { PRODUCTS } = require('./products');

const SERVICE_NAME = 'product-service';

// Khi đặt apiKey, các route /products yêu cầu header x-api-key đúng (gọi nội bộ giữa các dịch vụ).
function requireApiKey(apiKey) {
  return (req, res, next) => {
    if (!apiKey || req.get('x-api-key') === apiKey) {
      return next();
    }
    return res.status(401).json({ error: 'unauthorized' });
  };
}

function createApp({ version = 'dev', apiKey = '', products = PRODUCTS } = {}) {
  const app = express();
  app.disable('x-powered-by');

  app.get('/health', (req, res) => {
    res.json({ status: 'ok', service: SERVICE_NAME, version });
  });

  app.use('/products', requireApiKey(apiKey));

  app.get('/products', (req, res) => {
    res.json(products);
  });

  app.get('/products/:id', (req, res) => {
    const product = products.find((item) => item.id === req.params.id);
    if (!product) {
      return res.status(404).json({ error: 'product_not_found' });
    }
    return res.json(product);
  });

  app.use((req, res) => {
    res.status(404).json({ error: 'not_found' });
  });

  return app;
}

module.exports = { createApp, SERVICE_NAME };
