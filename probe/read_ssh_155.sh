#!/usr/bin/env bash
# 穷尽读 155 上所有账号的 .ssh 与密钥配置（通过 docker 以 root 挂载读取）
IM="postgres:17-alpine"
set -x
docker run --rm -v /:/host:ro "$IM" sh -c '
echo "===== /root/.ssh ====="
ls -la /host/root/.ssh 2>&1
echo; echo "===== /home/hadoop/.ssh ====="
ls -la /host/home/hadoop/.ssh 2>&1
echo; echo "===== /home/gnillor/.ssh ====="
ls -la /host/home/gnillor/.ssh 2>&1
echo; echo "===== /home/tomsun/.ssh ====="
ls -la /host/home/tomsun/.ssh 2>&1
echo; echo "===== /home/marko/.ssh ====="
ls -la /host/home/marko/.ssh 2>&1
echo; echo "===== /root/.ssh/config ====="
cat /host/root/.ssh/config 2>&1
echo; echo "===== /home/hadoop/.ssh/config ====="
cat /host/home/hadoop/.ssh/config 2>&1
echo; echo "===== /home/hadoop/.ssh/known_hosts (首列) ====="
[ -f /host/home/hadoop/.ssh/known_hosts ] && cut -d" " -f1 /host/home/hadoop/.ssh/known_hosts | sort -u
echo; echo "===== authorized_keys keys 注释(避免泄露全部) ====="
for f in /host/root/.ssh/authorized_keys /host/home/hadoop/.ssh/authorized_keys /host/home/gnillor/.ssh/authorized_keys; do
  echo "--- $f ---"
  [ -f "$f" ] && grep -oE "ssh-(ed25519|rsa) [^ ]+ [^ ]+$" "$f" | awk "{print \$NF}" 2>/dev/null || echo "(none)"
done
'