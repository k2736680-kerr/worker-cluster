#!/usr/bin/env bash
IM="postgres:17-alpine"
docker run --rm \
  -v /home/hadoop/.ssh/id_ed25519:/src/k:ro \
  -v /tmp:/dst \
  --entrypoint sh "$IM" -c 'cp /src/k /dst/kerr_id_ed25519; chown 1004 /dst/kerr_id_ed25519; chmod 600 /dst/kerr_id_ed25519'
echo "=== 155 用 hadoop 私钥免密连 10.0.30.55 ==="
ssh -i /tmp/kerr_id_ed25519 -o IdentitiesOnly=yes -o BatchMode=yes \
    -o ConnectTimeout=10 -o StrictHostKeyChecking=no \
    hadoop@10.0.30.55 'echo LOGIN_OK hostname=$(hostname) user=$(whoami)' 2>&1 | grep -aE 'LOGIN_OK|Permission denied|refused|timed out|Could not' | head -1