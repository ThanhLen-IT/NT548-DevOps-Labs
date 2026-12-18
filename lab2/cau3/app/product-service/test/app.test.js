'use strict';

const { test, describe, before, after } = require('node:test');
const assert = require('node:assert/strict');
const { createApp } = require('../src/app');

function startServer(app) {
  return new Promise((resolve) => {
    const server = app.listen(0, '127.0.0.1', () => {
      resolve({ server, baseUrl: `http://127.0.0.1:${server.address().port}` });
    });
  });
}

describe('product-service không bật API key', () => {
  let server;
  let baseUrl;

  before(async () => {
    ({ server, baseUrl } = await startServer(createApp({ version: '1.2.3' })));
  });

  after(() => server.close());

  test('GET /health trả về trạng thái và phiên bản', async () => {
    const res = await fetch(`${baseUrl}/health`);
    assert.equal(res.status, 200);
    assert.deepEqual(await res.json(), { status: 'ok', service: 'product-service', version: '1.2.3' });
  });

  test('GET /products trả về danh sách sản phẩm', async () => {
    const res = await fetch(`${baseUrl}/products`);
    assert.equal(res.status, 200);
    const body = await res.json();
    assert.ok(Array.isArray(body));
    assert.ok(body.length > 0);
    for (const product of body) {
      assert.equal(typeof product.id, 'string');
      assert.ok(Number.isInteger(product.price));
      assert.ok(Number.isInteger(product.stock));
    }
  });

  test('GET /products/:id trả về đúng sản phẩm', async () => {
    const res = await fetch(`${baseUrl}/products/p1`);
    assert.equal(res.status, 200);
    const body = await res.json();
    assert.equal(body.id, 'p1');
  });

  test('GET /products/:id trả 404 khi không tồn tại', async () => {
    const res = await fetch(`${baseUrl}/products/khong-co`);
    assert.equal(res.status, 404);
    assert.deepEqual(await res.json(), { error: 'product_not_found' });
  });

  test('route không tồn tại trả 404', async () => {
    const res = await fetch(`${baseUrl}/abc`);
    assert.equal(res.status, 404);
    assert.deepEqual(await res.json(), { error: 'not_found' });
  });

  test('không lộ header x-powered-by', async () => {
    const res = await fetch(`${baseUrl}/health`);
    assert.equal(res.headers.get('x-powered-by'), null);
  });
});

describe('product-service bật API key', () => {
  let server;
  let baseUrl;

  before(async () => {
    ({ server, baseUrl } = await startServer(createApp({ apiKey: 'secret-test' })));
  });

  after(() => server.close());

  test('/health không cần API key', async () => {
    const res = await fetch(`${baseUrl}/health`);
    assert.equal(res.status, 200);
  });

  test('/products từ chối khi thiếu API key', async () => {
    const res = await fetch(`${baseUrl}/products`);
    assert.equal(res.status, 401);
    assert.deepEqual(await res.json(), { error: 'unauthorized' });
  });

  test('/products từ chối khi sai API key', async () => {
    const res = await fetch(`${baseUrl}/products/p1`, { headers: { 'x-api-key': 'sai' } });
    assert.equal(res.status, 401);
  });

  test('/products chấp nhận API key đúng', async () => {
    const res = await fetch(`${baseUrl}/products/p1`, { headers: { 'x-api-key': 'secret-test' } });
    assert.equal(res.status, 200);
  });
});
