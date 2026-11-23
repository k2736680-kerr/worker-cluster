#!/usr/bin/env bash
# 用本地镜像 docker root 读 worker-01 的 clickhouse 配置
docker run --rm -v /etc/clickhouse-server:/ch:ro --entrypoint sh ray-cluster:2.58.0-py311-cpu -c '
echo "=== /ch ls ==="; ls -la /ch
echo "=== config.d ls ==="; ls -la /ch/config.d 2>&1
echo "=== config.d contents ==="
for f in /ch/config.d/*; do echo "-- $f --"; cat "$f"; done 2>&1
echo "=== config.xml relevant (ports/listen/prometheus) ==="
grep -nE "tcp_port|https_port|prometheus|9363|9000|listen_host|<host>|<port>[0-9]*</port>" /ch/config.xml 2>&1 | head -60
'