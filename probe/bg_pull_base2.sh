#!/usr/bin/env bash
# 多镜像源重试拉取 ray 基镜像并 tag 为本地名
LOG=/tmp/pull_base2.log
{
echo "start $(date)"
for m in docker.1ms.run docker.m.daocloud.io dockerproxy.net; do
  echo "=== try $m ==="
  if docker pull "$m/rayproject/ray:2.58.0-py311-cpu" > /tmp/pull_try.log 2>&1; then
    echo "PULL_OK_via=$m"
    docker tag "$m/rayproject/ray:2.58.0-py311-cpu" rayproject/ray:2.58.0-py311-cpu
    echo "TAG_OK rc=$?"
    touch /tmp/base_ready.flag
    break
  else
    echo "FAIL_via=$m"; tail -3 /tmp/pull_try.log
  fi
done
echo "done $(date)"
} >> "$LOG" 2>&1 < /dev/null
echo kicked