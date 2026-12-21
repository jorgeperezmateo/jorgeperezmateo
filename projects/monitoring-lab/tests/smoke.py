"""Integration smoke test against the disposable local Compose stack."""
import base64
import json
import os
import subprocess
import time
from urllib.parse import urlencode
from urllib.request import Request, urlopen

PROM = "http://127.0.0.1:19090"
GRAFANA = "http://127.0.0.1:13000"


def request_json(url, headers=None):
    with urlopen(Request(url, headers=headers or {}), timeout=5) as response:
        return json.load(response)


def query(expression):
    response = request_json(PROM + "/api/v1/query?" + urlencode({"query": expression}))
    assert response["status"] == "success"
    return [float(item["value"][1]) for item in response["data"]["result"]]


def wait_for(label, predicate, timeout=120):
    deadline = time.monotonic() + timeout
    while time.monotonic() < deadline:
        try:
            if predicate():
                print("PASS:", label, flush=True)
                return
        except (OSError, ValueError, KeyError, AssertionError):
            pass
        time.sleep(2)
    raise RuntimeError("Timed out: " + label)


def compose(*args):
    subprocess.run(["docker", "compose", *args], check=True)


def main():
    auth = base64.b64encode(("admin:" + os.environ["GRAFANA_LAB_PASSWORD"]).encode()).decode()
    headers = {"Authorization": "Basic " + auth}
    wait_for("Grafana healthy", lambda: request_json(GRAFANA + "/api/health")["database"] == "ok")
    wait_for("dashboard provisioned", lambda: request_json(GRAFANA + "/api/dashboards/uid/monitoring-lab", headers)["dashboard"]["uid"] == "monitoring-lab")
    wait_for("Windows dashboard provisioned", lambda: request_json(GRAFANA + "/api/dashboards/uid/windows-monitoring", headers)["dashboard"]["uid"] == "windows-monitoring")
    wait_for("Prometheus datasource healthy", lambda: request_json(GRAFANA + "/api/datasources/uid/lab-prometheus/health", headers).get("status") == "OK")
    wait_for("HTTP service up", lambda: query('probe_success{job="demo-http"}') == [1])
    wait_for("HTTP 200", lambda: query('probe_http_status_code{job="demo-http"}') == [200])
    wait_for("probe latency available", lambda: len(query('probe_duration_seconds{job="demo-http"}')) == 1)
    try:
        compose("stop", "demo")
        wait_for("outage detected", lambda: query('probe_success{job="demo-http"}') == [0])
        wait_for("alert firing", lambda: query('ALERTS{alertname="DemoServiceDown",alertstate="firing"}') == [1])
    finally:
        compose("start", "demo")
    wait_for("service recovered", lambda: query('probe_success{job="demo-http"}') == [1])
    wait_for("alert cleared", lambda: query('ALERTS{alertname="DemoServiceDown",alertstate="firing"}') == [])


if __name__ == "__main__":
    main()
