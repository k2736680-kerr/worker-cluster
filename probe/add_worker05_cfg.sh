#!/usr/bin/env bash
# 在 155 的 /home/hadoop/.ssh/config 幂等追加 worker-05 别名，并保持属主 hadoop(uid1001)/600
IM="postgres:17-alpine"
docker run --rm \
  -v /home/hadoop/.ssh/config:/cfg \
  --entrypoint sh "$IM" -c '
    echo "===== 追加前 config 末尾 ====="
    tail -8 /cfg
    echo "===== 幂等追加 ====="
    if grep -qE "^Host worker-05" /cfg; then
      echo "worker-05_ALREADY_PRESENT"
    else
      printf "\nHost worker-05\n    HostName 10.0.30.55\n    User hadoop\n    IdentityFile ~/.ssh/id_ed25519\n    IdentitiesOnly yes\n" >> /cfg
      echo "worker-05_APPENDED"
    fi
    echo "===== 追加后 config 末尾 ====="
    tail -7 /cfg
    chown 1001 /cfg
    chmod 600 /cfg
    echo "===== 属主/权限 ====="
    ls -l /cfg
  '