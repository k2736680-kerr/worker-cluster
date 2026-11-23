#!/usr/bin/env bash
# .55 上安装 clickhouse 26.6.1.1193 并配置监听 9363/9000
PW='hdfs@100.com'
LOG=/tmp/ch_install.log
{
echo "==== start $(date) ===="
# 1) 预装工具
echo 'hdfs@100.com' | sudo -S -p '' apt-get install -y apt-transport-https ca-certificates curl gnupg >/dev/null 2>&1
# 2) keyring
curl -fsSL 'https://packages.clickhouse.com/rpm/lts/repodata/repomd.xml.key' -o /tmp/ch.key && echo "key_dl_ok"
echo 'hdfs@100.com' | sudo -S -p '' gpg --batch --yes --dearmor -o /usr/share/keyrings/clickhouse-keyring.gpg /tmp/ch.key && echo "keyring_ok"
# 3) apt source
echo 'deb [signed-by=/usr/share/keyrings/clickhouse-keyring.gpg arch=amd64] https://packages.clickhouse.com/deb stable main' | sudo -S -p '' tee /etc/apt/sources.list.d/clickhouse.list >/dev/null
echo "source_ok"
# 4) update
echo 'hdfs@100.com' | sudo -S -p '' apt-get update 2>&1 | tail -3
echo "apt_update_done"
# 5) candidate
echo "candidate:"; echo 'hdfs@100.com' | sudo -S -p '' apt-cache policy clickhouse-server clickhouse-common-static clickhouse-client | grep -E '^clickhouse|Candidate'
# 6) install exact version
echo 'hdfs@100.com' | sudo -S -p '' apt-get install -y clickhouse-server=26.6.1.1193 clickhouse-client=26.6.1.1193 clickhouse-common-static=26.6.1.1193 2>&1 | tail -15
echo "install_rc=${PIPESTATUS[0]}"
echo "==== end $(date) ===="
} > "$LOG" 2>&1 < /dev/null
echo done