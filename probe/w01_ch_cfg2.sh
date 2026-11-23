#!/usr/bin/env bash
sudo -n true 2>/dev/null && echo CMD='hdfs@100.com' || true
echo 'hdfs@100.com' | sudo -S -p '' bash -c '
echo "=== sudo works as:"
id
echo "=== config.d ls ==="; ls -la /etc/clickhouse-server/config.d
echo "=== config.d contents ==="; for f in /etc/clickhouse-server/config.d/*; do echo "-- $f --"; cat "$f"; done
echo "=== config.xml ports/prometheus ==="; grep -nE "tcp_port|http_port|<prometheus|9363|<listen_host|<port>" /etc/clickhouse-server/config.xml | head -60
' 2>&1