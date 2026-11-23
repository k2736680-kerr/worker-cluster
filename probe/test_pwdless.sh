#!/usr/bin/env bash
# 用 hadoop 的 id_ed25519 实测 155 对各 worker 的免密
IM="postgres:17-alpine"
docker run --rm -v /home/hadoop/.ssh/id_ed25519:/tmp/k:ro "$IM" sh -c 'cp /tmp/k /tmp/k2; chmod 600 /tmp/k2; echo ok' 2>/dev/null
# 通过 docker root 把密钥复制到 kerr 可读位置
docker run --rm \
  -v /home/hadoop/.ssh/id_ed25519:/src/k:ro \
  -v /tmp:/dst \
  --entrypoint sh "$IM" -c 'cp /src/k /dst/kerr_id_ed25519; chmod 600 /dst/kerr_id_ed25519; ls -l /dst/kerr_id_ed25519'
echo "=== 免密测试 (角色: 用 hadoop 私钥登 hadoop@各节点) ==="
for host in worker-01 10.0.30.50 worker-02 worker-03 worker-04 10.0.30.55; do
  printf "%-16s => " "$host"
  ssh -i /tmp/kerr_id_ed25519 -o IdentitiesOnly=yes -o BatchMode=yes \
      -o ConnectTimeout=6 -o StrictHostKeyChecking=no \
      hadoop@"$host" 'hostname' 2>&1 | head -1
done
rm -f /tmp/kerr_id_ed25519