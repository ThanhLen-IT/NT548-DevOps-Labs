'use strict';

const { randomUUID } = require('node:crypto');
const express = require('express');
const { ProductServiceError } = require('./product-client');

const SERVICE_NAME = 'order-service';

function validateOrder(body) {
  const { productId, quantity } = body ?? {};
  if (typeof productId !== 'string' || productId.trim() === '') {
    return 'productId phải là chuỗi khác rỗng';
  }
  if (!Number.isInteger(quantity) || quantity < 1 || quantity > 100) {
    return 'quantity phải là số nguyên từ 1 đến 100';
  }
  return null;
}

// Dịch vụ không lưu trạng thái: mỗi đơn hàng được tính và trả về ngay,
// nên chạy nhiều replica trên Kubernetes vẫn cho kết quả nhất quán.
function createApp({ productClient, version = 'dev', logger = console } = {}) {
  if (!productClient) {
    throw new Error('productClient là bắt buộc');
  }

  const app = express();
  app.disable('x-powered-by');
  app.use(express.json({ limit: '10kb' }));

  app.get('/health', (req, res) => {
    res.json({ status: 'ok', service: SERVICE_NAME, version });
  });

  app.post('/orders', async (req, res) => {
    const validationError = validateOrder(req.body);
    if (validationError) {
      return res.status(400).json({ error: 'invalid_order', message: validationError });
    }

    const { productId, quantity } = req.body;
    let product;
    try {
      product = await productClient.getProduct(productId);
    } catch (err) {
      if (err instanceof ProductServiceError) {
        logger.error(err.message);
        return res.status(503).json({ error: 'product_service_unavailable' });
      }
      throw err;
    }

    if (!product) {
      return res.status(404).json({ error: 'product_not_found' });
    }
    if (quantity > product.stock) {
      return res.status(409).json({ error: 'insufficient_stock', available: product.stock });
    }

    return res.status(201).json({
      id: randomUUID(),
      productId: product.id,
      productName: product.name,
      quantity,
      unitPrice: product.price,
      total: product.price * quantity,
      createdAt: new Date().toISOString(),
      servedBy: version,
    });
  });

  app.use((req, res) => {
    res.status(404).json({ error: 'not_found' });
  });

  // Express nhận diện error handler qua đủ 4 tham số, kể cả khi không dùng _next.
  app.use((err, req, res, _next) => {
    if (err.type === 'entity.parse.failed') {
      return res.status(400).json({ error: 'invalid_json' });
    }
    logger.error(err);
    return res.status(500).json({ error: 'internal_error' });
  });

  return app;
}

module.exports = { createApp, validateOrder, SERVICE_NAME };
