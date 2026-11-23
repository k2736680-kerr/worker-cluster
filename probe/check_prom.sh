#!/usr/bin/env bash
docker run --rm -v /data/stacks/prometheus:/etc/prometheus --entrypoint promtool prom/prometheus:v3.14.0 check config /etc/prometheus/prometheus.yml 2>&1 | tail -8