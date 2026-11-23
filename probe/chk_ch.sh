#!/usr/bin/env bash
# 在 .55 确认 clickhouse tcp 端口并启动
echo hdfs@100.com | sudo -S bash -c '
echo "== tcp_port 配置 =="
grep -rn "tcp_port" /etc/clickhouse-server/config.xml /etc/clickhouse-server/config.d/ 2>/dev/null
echo "== systemd 状态 =="
systemctl is-enabled clickhouse-server 2>&1
echo "== start =="
systemctl enable --now clickhouse-server 2>&1 | head -6
echo "== start rc=$? =="
echo "== 启动后监听 =="
ss -ltn | grep -aE "9363|9000" || echo "(仍无 9363/9000)"
echo "== server 进程 =="
ps -eo pid,stat,cmd | grep "clickhouse-server --config" | grep -av grep
'