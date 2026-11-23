#!/usr/bin/env bash
# 155 上用 docker root 给 /etc/hosts 追加 worker-05（幂等）
docker run --rm -v /:/host:rw --entrypoint sh postgres:17-alpine -c 'grep -q "worker-05" /host/etc/hosts && echo ALREADY || { printf "10.0.30.55  worker-05\n" >> /host/etc/hosts; echo APPENDED; }; echo ----TAIL----; tail -4 /host/etc/hosts'