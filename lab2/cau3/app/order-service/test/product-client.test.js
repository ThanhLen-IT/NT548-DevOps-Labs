'use strict';

// Kiểm tra giao tiếp HTTP thật giữa order-service và một product-service giả lập.
const { test, describe, before, after } = require('node:test');
const assert = require('node:assert/strict');
const http = require('node:http');
const { createProductClient, ProductServiceError } = require('../src/product-client');

describe('createProductClient', () => {
  let server;
  let baseUrl;
  const received = [];

  before(async () => {
    server = http.createServer((req, res) => {
      received.push({ url: req.url, apiKey: req.headers['x-api-key'] });
      if (req.url === '/products/p1') {
        res.writeHead(200, { 'content-type': 'application/json' });
        res.end(JSON.stringify({ id: 'p1', name: 'Bàn phím cơ', price: 850000, stock: 10 }));
      } else if (req.url === '/products/loi') {
        res.writeHead(500);
        res.end();
      } else if (req.url === '/products/cham') {
        setTimeout(() => res.end('{}'), 500);
      } else {
        res.writeHead(404);
        res.end();
      }
    });
    await new Promise((resolve) => server.listen(0, '127.0.0.1', resolve));
    baseUrl = `http://127.0.0.1:${server.address().port}`;
  });

  after(() => {
    server.closeAllConnections();
    server.close();
  });

  test('bắt buộc có baseUrl', () => {
    assert.throws(() => createProductClient({}), /PRODUCT_SERVICE_URL/);
  });

  test('lấy sản phẩm và gửi kèm API key', async () => {
    const client = createProductClient({ baseUrl: `${baseUrl}/`, apiKey: 'k1' });
    const product = await client.getProduct('p1');
    assert.equal(product.name, 'Bàn phím cơ');
    assert.deepEqual(received.at(-1), { url: '/products/p1', apiKey: 'k1' });
  });

  test('không gửi header khi không có API key', async () => {
    const client = createProductClient({ baseUrl });
    await client.getProduct('p1');
    assert.equal(received.at(-1).apiKey, undefined);
  });

  test('mã hóa id trong URL', async () => {
    const client = createProductClient({ baseUrl });
    assert.equal(await client.getProduct('a/b'), null);
    assert.equal(received.at(-1).url, '/products/a%2Fb');
  });

  test('trả null khi sản phẩm không tồn tại', async () => {
    const client = createProductClient({ baseUrl });
    assert.equal(await client.getProduct('khong-co'), null);
  });

  test('ném ProductServiceError khi product-service trả 5xx', async () => {
    const client = createProductClient({ baseUrl });
    await assert.rejects(client.getProduct('loi'), ProductServiceError);
  });

  test('ném ProductServiceError khi quá thời gian chờ', async () => {
    const client = createProductClient({ baseUrl, timeoutMs: 100 });
    await assert.rejects(client.getProduct('cham'), ProductServiceError);
  });

  test('ném ProductServiceError khi không kết nối được', async () => {
    const client = createProductClient({ baseUrl: 'http://127.0.0.1:1' });
    await assert.rejects(client.getProduct('p1'), ProductServiceError);
  });
});
