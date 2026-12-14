'use strict';

const { test, describe, before, after, beforeEach } = require('node:test');
const assert = require('node:assert/strict');
const { createApp, validateOrder } = require('../src/app');
const { ProductServiceError } = require('../src/product-client');

const PRODUCTS = {
  p1: { id: 'p1', name: 'Bàn phím cơ', price: 850000, stock: 10 },
  p3: { id: 'p3', name: 'Tai nghe', price: 1200000, stock: 0 },
};

// product-service giả để kiểm tra logic của order-service mà không cần mạng.
function fakeProductClient() {
  return {
    mode: 'ok',
    async getProduct(id) {
      if (this.mode === 'down') throw new ProductServiceError('mất kết nối');
      if (this.mode === 'bug') throw new Error('lỗi không mong muốn');
      return PRODUCTS[id] ?? null;
    },
  };
}

const silentLogger = { error() {} };

function postOrder(baseUrl, body, raw = false) {
  return fetch(`${baseUrl}/orders`, {
    method: 'POST',
    headers: { 'content-type': 'application/json' },
    body: raw ? body : JSON.stringify(body),
  });
}

describe('validateOrder', () => {
  test('chấp nhận đơn hợp lệ', () => {
    assert.equal(validateOrder({ productId: 'p1', quantity: 2 }), null);
  });

  test('từ chối productId rỗng hoặc sai kiểu', () => {
    assert.match(validateOrder({ productId: '  ', quantity: 1 }), /productId/);
    assert.match(validateOrder({ productId: 5, quantity: 1 }), /productId/);
    assert.match(validateOrder(undefined), /productId/);
  });

  test('từ chối quantity không hợp lệ', () => {
    for (const quantity of [0, -1, 1.5, '2', 101, null]) {
      assert.match(validateOrder({ productId: 'p1', quantity }), /quantity/);
    }
  });
});

describe('createApp', () => {
  test('bắt buộc truyền productClient', () => {
    assert.throws(() => createApp(), /productClient/);
  });
});

describe('order-service HTTP API', () => {
  let server;
  let baseUrl;
  const client = fakeProductClient();

  before(async () => {
    const app = createApp({ productClient: client, version: '2.0.0', logger: silentLogger });
    await new Promise((resolve) => {
      server = app.listen(0, '127.0.0.1', resolve);
    });
    baseUrl = `http://127.0.0.1:${server.address().port}`;
  });

  beforeEach(() => {
    client.mode = 'ok';
  });

  after(() => server.close());

  test('GET /health trả về trạng thái và phiên bản', async () => {
    const res = await fetch(`${baseUrl}/health`);
    assert.equal(res.status, 200);
    assert.deepEqual(await res.json(), { status: 'ok', service: 'order-service', version: '2.0.0' });
  });

  test('POST /orders tạo đơn và tính tổng tiền', async () => {
    const res = await postOrder(baseUrl, { productId: 'p1', quantity: 3 });
    assert.equal(res.status, 201);
    const order = await res.json();
    assert.equal(order.productName, 'Bàn phím cơ');
    assert.equal(order.unitPrice, 850000);
    assert.equal(order.total, 2550000);
    assert.equal(order.servedBy, '2.0.0');
    assert.match(order.id, /^[0-9a-f-]{36}$/);
  });

  test('POST /orders trả 400 khi dữ liệu sai', async () => {
    const res = await postOrder(baseUrl, { productId: 'p1', quantity: 0 });
    assert.equal(res.status, 400);
    assert.equal((await res.json()).error, 'invalid_order');
  });

  test('POST /orders trả 400 khi JSON hỏng', async () => {
    const res = await postOrder(baseUrl, '{"productId":', true);
    assert.equal(res.status, 400);
    assert.deepEqual(await res.json(), { error: 'invalid_json' });
  });

  test('POST /orders trả 404 khi sản phẩm không tồn tại', async () => {
    const res = await postOrder(baseUrl, { productId: 'khong-co', quantity: 1 });
    assert.equal(res.status, 404);
    assert.deepEqual(await res.json(), { error: 'product_not_found' });
  });

  test('POST /orders trả 409 khi hết hàng', async () => {
    const res = await postOrder(baseUrl, { productId: 'p3', quantity: 1 });
    assert.equal(res.status, 409);
    assert.deepEqual(await res.json(), { error: 'insufficient_stock', available: 0 });
  });

  test('POST /orders trả 503 khi product-service không phản hồi', async () => {
    client.mode = 'down';
    const res = await postOrder(baseUrl, { productId: 'p1', quantity: 1 });
    assert.equal(res.status, 503);
    assert.deepEqual(await res.json(), { error: 'product_service_unavailable' });
  });

  test('lỗi không mong muốn trả 500', async () => {
    client.mode = 'bug';
    const res = await postOrder(baseUrl, { productId: 'p1', quantity: 1 });
    assert.equal(res.status, 500);
    assert.deepEqual(await res.json(), { error: 'internal_error' });
  });

  test('route không tồn tại trả 404', async () => {
    const res = await fetch(`${baseUrl}/abc`);
    assert.equal(res.status, 404);
  });
});
