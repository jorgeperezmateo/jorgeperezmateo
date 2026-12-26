# HTTP and Windows infrastructure monitoring

[Español: full technical procedure](README.md) · [HTTP validation](evidence/README.md) · [Windows incident (Spanish)](WINDOWS.md)

## Executive summary and objective
Reproduce HTTP service interruption, alert detection and recovery; optionally monitor the storage of a personal Windows host.

## Architecture and implementation
Docker Compose runs an internal NGINX demo service, Blackbox Exporter, Prometheus rules and a provisioned Grafana dashboard. Prometheus and Grafana bind to loopback; optional Windows Exporter supplies host metrics.

## Troubleshooting
A controlled demo HTTP outage was detected and recovered. Separately, a real personal-computer storage alert triggered above 90% usage. Manual investigation and cleanup recovered 155.17 GiB, reducing usage from 94.18% to 77.42%.

## Validation and evidence
- Ten integration checks recorded in CI, including outage and recovery.
- Local HTTP deployment on 21 December 2026: PENDING and return to INACTIVE observed; FIRING demonstrated in CI, not captured locally.
- [HTTP evidence](evidence/README.md) and [Windows storage incident](WINDOWS.md).

## Reproduction, security and limitations
Follow the [Compose procedure](README.md#puesta-en-marcha), using isolated lab services and loopback bindings. Windows metrics are optional. Exact recovery time was not measured; this is a personal lab and does not establish production monitoring or availability guarantees.
