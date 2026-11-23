#!/usr/bin/env bash
IM="postgres:17-alpine"
docker run --rm -v /:/host:ro "$IM" sh -c '
echo "===== /home/hadoop/.ssh/config ====="
cat /host/home/hadoop/.ssh/config
echo; echo "===== /root/.ssh/config ====="
cat /host/root/.ssh/config 2>&1
echo; echo "===== /root/.ssh/id_rsa.pub (注释) ====="
awk "{print \$NF}" /host/root/.ssh/id_rsa.pub 2>/dev/null
echo "===== /home/hadoop/.ssh/authorized_keys (注释) ====="
awk "{\$1=\"\";\$2=\"\";print}" /host/home/hadoop/.ssh/authorized_keys 2>/dev/null
echo "===== /root/.ssh/authorized_keys (注释) ====="
awk "{\$1=\"\";\$2=\"\";print}" /host/root/.ssh/authorized_keys 2>/dev/null
echo; echo "===== 各 admin known_hosts 是否含 10.0.30.x ====="
for f in /host/root/.ssh/known_hosts /host/home/hadoop/.ssh/known_hosts /host/home/gnillor/.ssh/known_hosts; do
  echo "--- $f ---"
  [ -f "$f" ] && grep -aoE "[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+" "$f" | sort -u | tr "\n" " "; echo
done
'