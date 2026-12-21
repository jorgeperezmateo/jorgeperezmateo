"""Check both private HTTP targets, including the deliberate test drift."""
import sys
import urllib.request

drift = len(sys.argv) > 1 and sys.argv[1] == "drift"
for node in ("web1", "web2"):
    with urllib.request.urlopen(f"http://{node}:8080/index.html", timeout=5) as response:
        assert response.status == 200
        body = response.read().decode("utf-8")
    if drift and node == "web1":
        assert body == "DRIFT", body
    else:
        assert f"Nodo: {node}" in body, body
        assert "Configuración gestionada por Ansible" in body, body
    print(f"PASS: {node} HTTP 200; expected content")
