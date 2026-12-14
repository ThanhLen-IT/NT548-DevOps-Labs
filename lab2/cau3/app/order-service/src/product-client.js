'use strict';

// Lỗi khi không gọi được product-service (mất kết nối, quá thời gian, trả lỗi 5xx...).
class ProductServiceError extends Error {
  constructor(message) {
    super(message);
    this.name = 'ProductServiceError';
  }
}

function createProductClient({ baseUrl, apiKey = '', timeoutMs = 2000 }) {
  if (!baseUrl) {
    throw new Error('PRODUCT_SERVICE_URL chưa được cấu hình');
  }
  // Bỏ dấu / cuối để ghép đường dẫn không bị //
  const root = baseUrl.endsWith('/') ? baseUrl.slice(0, -1) : baseUrl;

  return {
    // Trả về sản phẩm, null nếu không tồn tại; ném ProductServiceError nếu product-service lỗi.
    async getProduct(id) {
      const headers = apiKey ? { 'x-api-key': apiKey } : {};
      let res;
      try {
        res = await fetch(`${root}/products/${encodeURIComponent(id)}`, {
          headers,
          signal: AbortSignal.timeout(timeoutMs),
        });
      } catch (err) {
        throw new ProductServiceError(`không gọi được product-service: ${err.message}`);
      }

      if (res.status === 404) {
        return null;
      }
      if (!res.ok) {
        throw new ProductServiceError(`product-service trả về HTTP ${res.status}`);
      }
      return res.json();
    },
  };
}

module.exports = { createProductClient, ProductServiceError };
