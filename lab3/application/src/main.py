"""Ung dung microservices mau cho Lab 3 (NT548).

Mot file, ba vai tro (chon bang bien moi truong SERVICE_ROLE):
  gateway : API Gateway, nhan request tu ben ngoai va chuyen den hai dich vu con
  product : Product Service, danh sach san pham
  order   : Order Service, tao va xem don hang (goi Product Service de lay gia)

Moi dich vu mo cong 8080 va co /metrics theo dinh dang Prometheus:
  http_requests_total{method,path,status}            - so request
  http_request_duration_seconds{method,path,status}  - do tre (histogram)

Chi dung thu vien chuan cua Python nen khong can pip install.
/health va /metrics khong duoc dem vao metrics de probe cua Kubernetes
khong lam sai so lieu request rate.
"""
import json
import os
import random
import signal
import sys
import threading
import time
import urllib.error
import urllib.request
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import urlparse

ROLE = os.environ.get("SERVICE_ROLE", "gateway")
PORT = int(os.environ.get("PORT", "8080"))
PRODUCT_URL = os.environ.get("PRODUCT_URL", "http://product-service:8080")
ORDER_URL = os.environ.get("ORDER_URL", "http://order-service:8080")
UPSTREAM_TIMEOUT = float(os.environ.get("UPSTREAM_TIMEOUT", "3"))
BUCKETS = (0.005, 0.01, 0.025, 0.05, 0.1, 0.25, 0.5, 1.0, 2.5, 5.0, 10.0)


class Metrics:
    """Luu bo dem request va histogram do tre trong bo nho."""

    def __init__(self):
        self.lock = threading.Lock()
        self.requests = {}  # (method, path, status) -> so request
        self.hist = {}      # (method, path, status) -> [bucket..., sum, count]

    def observe(self, method, path, status, seconds):
        key = (method, path, str(status))
        with self.lock:
            self.requests[key] = self.requests.get(key, 0) + 1
            h = self.hist.setdefault(key, [0] * len(BUCKETS) + [0.0, 0])
            for i, bound in enumerate(BUCKETS):
                if seconds <= bound:
                    h[i] += 1
            h[-2] += seconds
            h[-1] += 1

    def render(self):
        lines = [
            "# HELP http_requests_total Total number of HTTP requests handled.",
            "# TYPE http_requests_total counter",
        ]
        with self.lock:
            for (m, p, s), n in sorted(self.requests.items()):
                lines.append(f'http_requests_total{{method="{m}",path="{p}",status="{s}"}} {n}')
            lines += [
                "# HELP http_request_duration_seconds HTTP request latency in seconds.",
                "# TYPE http_request_duration_seconds histogram",
            ]
            for (m, p, s), h in sorted(self.hist.items()):
                labels = f'method="{m}",path="{p}",status="{s}"'
                for i, bound in enumerate(BUCKETS):
                    lines.append(f'http_request_duration_seconds_bucket{{{labels},le="{bound}"}} {h[i]}')
                lines.append(f'http_request_duration_seconds_bucket{{{labels},le="+Inf"}} {h[-1]}')
                lines.append(f"http_request_duration_seconds_sum{{{labels}}} {h[-2]:.6f}")
                lines.append(f"http_request_duration_seconds_count{{{labels}}} {h[-1]}")
        return "\n".join(lines) + "\n"


METRICS = Metrics()

# ---------------------------------------------------------------- du lieu mau
PRODUCTS = {
    1: {"id": 1, "name": "Laptop", "price": 15000000},
    2: {"id": 2, "name": "Chuot khong day", "price": 250000},
    3: {"id": 3, "name": "Ban phim co", "price": 1200000},
}
ORDERS = [{"id": 1, "product_id": 2, "quantity": 1, "total": 250000}]
ORDERS_LOCK = threading.Lock()


# ------------------------------------------------------- goi dich vu phia sau
def call_upstream(method, url, body=None):
    """Goi dich vu khac. Tra ve (status, du lieu JSON)."""
    data = json.dumps(body).encode() if body is not None else None
    req = urllib.request.Request(url, data=data, method=method,
                                 headers={"Content-Type": "application/json"})
    try:
        with urllib.request.urlopen(req, timeout=UPSTREAM_TIMEOUT) as resp:
            return resp.status, json.loads(resp.read() or b"{}")
    except urllib.error.HTTPError as e:
        try:
            return e.code, json.loads(e.read() or b"{}")
        except ValueError:
            return e.code, {"error": "upstream error"}
    except TimeoutError:
        return 504, {"error": "upstream timeout"}
    except (urllib.error.URLError, OSError):
        return 502, {"error": "upstream unavailable"}


def parse_json(raw):
    try:
        return json.loads(raw or b"{}"), None
    except ValueError:
        return None, "invalid JSON body"


# ------------------------------------------------------------------ cac route
# Moi ham tra ve (status, payload, nhan_path). Nhan path co dinh (vd /products/{id})
# de metrics khong bi nhieu nhan khac nhau.
def route_product(method, path, query, raw):
    if method == "GET" and path == "/products":
        return 200, list(PRODUCTS.values()), "/products"
    if method == "GET" and path.startswith("/products/"):
        pid = path.rsplit("/", 1)[1]
        if pid.isdigit() and int(pid) in PRODUCTS:
            return 200, PRODUCTS[int(pid)], "/products/{id}"
        return 404, {"error": "product not found"}, "/products/{id}"
    return 404, {"error": "not found"}, "other"


def route_order(method, path, query, raw):
    if method == "GET" and path == "/orders":
        with ORDERS_LOCK:
            return 200, list(ORDERS), "/orders"
    if method == "POST" and path == "/orders":
        body, err = parse_json(raw)
        body = body if isinstance(body, dict) else {}
        pid, qty = body.get("product_id"), body.get("quantity", 1)
        if err or not isinstance(pid, int) or not isinstance(qty, int) or qty < 1:
            return 400, {"error": err or "product_id and quantity must be integers"}, "/orders"
        status, product = call_upstream("GET", f"{PRODUCT_URL}/products/{pid}")
        if status == 404:
            return 404, {"error": "product not found"}, "/orders"
        if status != 200:
            return 502, {"error": "product service unavailable"}, "/orders"
        with ORDERS_LOCK:
            order = {"id": len(ORDERS) + 1, "product_id": pid, "quantity": qty,
                     "total": product["price"] * qty}
            ORDERS.append(order)
        return 201, order, "/orders"
    return 404, {"error": "not found"}, "other"


def route_gateway(method, path, query, raw):
    if method == "GET" and path == "/":
        return 200, {"service": "api-gateway",
                     "endpoints": ["/api/products", "/api/products/{id}", "/api/orders",
                                   "/api/slow", "/api/error"]}, "/"
    if method == "GET" and path == "/api/products":
        s, d = call_upstream("GET", f"{PRODUCT_URL}/products")
        return s, d, "/api/products"
    if method == "GET" and path.startswith("/api/products/"):
        s, d = call_upstream("GET", f"{PRODUCT_URL}/products/{path.rsplit('/', 1)[1]}")
        return s, d, "/api/products/{id}"
    if method == "GET" and path == "/api/orders":
        s, d = call_upstream("GET", f"{ORDER_URL}/orders")
        return s, d, "/api/orders"
    if method == "POST" and path == "/api/orders":
        body, err = parse_json(raw)
        if err:
            return 400, {"error": err}, "/api/orders"
        s, d = call_upstream("POST", f"{ORDER_URL}/orders", body)
        return s, d, "/api/orders"
    if method == "GET" and path == "/api/slow":
        time.sleep(random.uniform(0.3, 1.2))
        return 200, {"message": "slow response"}, "/api/slow"
    if method == "GET" and path == "/api/error":
        return 500, {"error": "simulated server error"}, "/api/error"
    return 404, {"error": "not found"}, "other"


ROUTERS = {"gateway": route_gateway, "product": route_product, "order": route_order}
ROUTER = ROUTERS[ROLE]


# --------------------------------------------------------------- HTTP server
class Handler(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"
    server_version = "nt548-lab3"

    def log_message(self, fmt, *args):
        sys.stdout.write("%s %s\n" % (self.address_string(), fmt % args))
        sys.stdout.flush()

    def _send(self, status, body, content_type="application/json"):
        data = body if isinstance(body, bytes) else json.dumps(body).encode()
        self.send_response(status)
        self.send_header("Content-Type", content_type)
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def _handle(self, method):
        parsed = urlparse(self.path)
        try:
            length = int(self.headers.get("Content-Length") or 0)
        except ValueError:
            length = 0
        raw = self.rfile.read(length) if length > 0 else b""

        if method == "GET" and parsed.path == "/metrics":
            self._send(200, METRICS.render().encode(), "text/plain; version=0.0.4; charset=utf-8")
            return
        if method == "GET" and parsed.path in ("/health", "/healthz"):
            self._send(200, {"status": "ok", "service": ROLE})
            return

        start = time.perf_counter()
        try:
            status, payload, label = ROUTER(method, parsed.path, parsed.query, raw)
        except Exception as exc:  # loi khong luong truoc -> 500
            print("unhandled error:", exc, flush=True)
            status, payload, label = 500, {"error": "internal error"}, "other"
        METRICS.observe(method, label, status, time.perf_counter() - start)
        self._send(status, payload)

    def do_GET(self):
        self._handle("GET")

    def do_POST(self):
        self._handle("POST")


def main():
    server = ThreadingHTTPServer(("0.0.0.0", PORT), Handler)
    server.daemon_threads = True
    # Python lam PID 1 trong container khong tu thoat khi nhan SIGTERM, nen tu xu ly.
    signal.signal(signal.SIGTERM, lambda *_: threading.Thread(target=server.shutdown).start())
    print(f"{ROLE} dang chay tren cong {PORT}", flush=True)
    server.serve_forever()


if __name__ == "__main__":
    main()
