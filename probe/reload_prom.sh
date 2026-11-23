#!/usr/bin/env bash
# 155: 校验 prometheus 配置并重载
cmd() { echo "=== $1 ==="; shift; "$@"; }
echo "=== promtool check config ==="
docker run --rm -v /data/stacks/prometheus:/etc/prometheus prom/prometheus:v3.14.0 promtool check config /etc/prometheus/prometheus.yml 2>&1 | tail -8
echo "=== reload (SIGHUP) ==="
docker kill --signal=SIGHUP prometheus 2>&1
sleep 3
echo "=== prometheus status ==="
docker ps --filter name=prometheus --format '{{.Names}}  {{.Status}}'