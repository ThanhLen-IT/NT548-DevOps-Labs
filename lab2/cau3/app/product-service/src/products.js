'use strict';

// Dữ liệu mẫu trong bộ nhớ; giá tính bằng VND (số nguyên).
const PRODUCTS = Object.freeze([
  Object.freeze({ id: 'p1', name: 'Bàn phím cơ', price: 850000, stock: 10 }),
  Object.freeze({ id: 'p2', name: 'Chuột không dây', price: 320000, stock: 25 }),
  Object.freeze({ id: 'p3', name: 'Tai nghe', price: 1200000, stock: 0 }),
  Object.freeze({ id: 'p4', name: 'Màn hình', price: 3500000, stock: 5 }),
]);

module.exports = { PRODUCTS };
