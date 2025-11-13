import os
import random
import time
from threading import Thread

from flask import Flask, jsonify
from prometheus_client import Counter, Gauge, Histogram, generate_latest, CollectorRegistry, CONTENT_TYPE_LATEST


app = Flask(__name__)

registry = CollectorRegistry()

REQUEST_COUNT = Counter(
    "demo_app_requests_total",
    "Total number of requests handled by the demo app.",
    ["endpoint"],
    registry=registry,
)

CPU_USAGE = Gauge(
    "demo_app_cpu_usage_percent",
    "Mocked CPU usage percentage for the demo app.",
    registry=registry,
)

MEMORY_USAGE = Gauge(
    "demo_app_memory_usage_megabytes",
    "Mocked memory usage in megabytes for the demo app.",
    registry=registry,
)

REQUEST_LATENCY = Histogram(
    "demo_app_request_latency_seconds",
    "Histogram of request latencies for the / endpoint.",
    registry=registry,
    buckets=(0.05, 0.1, 0.2, 0.5, 1, 2),
)

APP_HEALTH = Gauge(
    "demo_app_health_status",
    "Health status of the demo application (1 healthy, 0 unhealthy).",
    registry=registry,
)


def mock_metric_updater():
    """Continuously update mock CPU and memory usage metrics."""
    while True:
        cpu_value = random.uniform(20, 95)
        mem_value = random.uniform(100, 512)
        CPU_USAGE.set(cpu_value)
        MEMORY_USAGE.set(mem_value)
        APP_HEALTH.set(1 if cpu_value < 90 else 0)
        time.sleep(5)


@app.route("/")
def index():
    start_time = time.time()
    payload = {
        "message": "Demo app is running",
        "hostname": os.uname().nodename,
        "timestamp": time.time(),
    }
    REQUEST_COUNT.labels(endpoint="/").inc()
    latency = time.time() - start_time
    REQUEST_LATENCY.observe(latency)
    return jsonify(payload)


@app.route("/healthz")
def health():
    REQUEST_COUNT.labels(endpoint="/healthz").inc()
    return jsonify({"status": "ok"}), 200


@app.route("/metrics")
def metrics():
    REQUEST_COUNT.labels(endpoint="/metrics").inc()
    data = generate_latest(registry)
    return data, 200, {"Content-Type": CONTENT_TYPE_LATEST}


def main() -> None:
    updater = Thread(target=mock_metric_updater, daemon=True)
    updater.start()
    app.run(host="0.0.0.0", port=8000)


if __name__ == "__main__":
    main()

