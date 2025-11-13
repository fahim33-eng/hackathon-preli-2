# Hackathon Observability Stack

This repository provides a lightweight, dockerised observability stack that monitors a demo web service and surfaces metrics, dashboards, and alerts.

## Stack Overview

- **Demo App (`app/`)**: Flask service exposing `"/"` and `"/metrics"` endpoints with mocked CPU, memory, latency, and health metrics.
- **Prometheus**: Scrapes the demo app and Node Exporter, evaluates alert rules defined in `alert.rules.yml`.
- **Node Exporter**: Provides host-level CPU and memory metrics.
- **Grafana**: Pre-provisioned dashboard (`grafana-dashboard.json`) and Prometheus datasource.
- **Alert Dispatcher**: Optional helper script `alert_dispatcher.sh` that polls the Prometheus alerts API and appends active alerts to `alert-dispatch.log`.

## Prerequisites

- Docker & Docker Compose
- `curl` and `python3` (for the alert dispatcher script)

## Usage

```bash
docker compose up -d
```

Services:

- Demo App: http://localhost:8002
- Prometheus: http://localhost:9090
- Node Exporter: http://localhost:9100/metrics
- Grafana: http://localhost:3000 (credentials: `admin` / `admin`)

### Triggering Alerts

- The `DemoAppHighCPU` alert fires when `demo_app_cpu_usage_percent` exceeds `70` for more than 1 minute.
- The `DemoAppUnhealthy` alert fires if the app reports an unhealthy gauge or becomes unreachable.

Adjust the thresholds or the mock metric generator in `app/app.py` to test different scenarios.

### Alert Dispatcher Script

Run the script to simulate an alert dispatch log:

```bash
chmod +x alert_dispatcher.sh
./alert_dispatcher.sh --once
```

Use the `PROM_URL`, `LOG_FILE`, and `INTERVAL` environment variables to customise behaviour.

### Grafana Dashboard Screenshot

After the stack is up and data is flowing, open Grafana, load the **Hackathon Demo Observability** dashboard, and capture a screenshot showing the panels and an example alert state. Save the screenshot in the repository (for example as `grafana-dashboard.png`) to fulfil the hackathon deliverable.

## Tear Down

```bash
docker compose down
```

