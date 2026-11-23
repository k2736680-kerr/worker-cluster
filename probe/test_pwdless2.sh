#!/usr/bin/env bash
IM="postgres:17-alpine"
docker run --rm \
  -v /home/hadoop/.ssh/id_ed25519:/src/k:ro \
  -v /tmp:/dst \
  --entrypoint sh "$IM" -c 'cp /src/k /dst/kerr_id_ed25519; chown 1004 /dst/kerr_id_ed25519; chmod 600 /dst/kerr_id_ed25519; ls -l /dst/kerr_id_ed25519'
echo "=== 免密实测: 155(kerr 借用 hadoop 私钥) -> hadoop@节点 ==="
for host in worker-01 worker-02 worker-03 worker-04 10.0.30.55; do
  printf "%-14s => " "$host"
  ssh -i /tmp/kerr_id_ed25519 -o IdentitiesOnly=yes -o BatchMode=yes \
      -o ConnectTimeout=8 -o StrictHostKeyChecking=no \
      hadoop@"$host" 'echo LOGIN_OK hostname=$(hostname) user=$(whoami)' 2>&1 | grep -aE 'LOGIN_OK|Permission denied|refused|timed out|No route|Could not' | head -1
done