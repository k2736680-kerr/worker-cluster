#!/usr/bin/env bash
# 从可达镜像源预拉基镜像并 tag 为本地名，避免 docker build 直连 docker.io
LOG=/tmp/pull_base.log
:
: > "$LOG"
: >> "$LOG" echo "start $(date)"
docker pull docker.1ms.run/rayproject/ray:2.58.0-py311-cpu >> "$LOG" 2>&1
echo "pull_rc=$?" >> "$LOG"
docker tag docker.1ms.run/rayproject/ray:2.58.0-py311-cpu rayproject/ray:2.58.0-py311-cpu && echo TAG_OK >> "$LOG"
echo "=== try node-exporter ===" >> "$LOG"
docker pull docker.1ms.run/prom/node-exporter:v1.9.1 >> "$LOG" 2>&1
echo "ne_rc=$?" >> "$LOG"
docker tag docker.1ms.run/prom/node-exporter:v1.9.1 prom/node-exporter:v1.9.1 && echo NE_TAG_OK >> "$LOG"
echo "done $(date)" >> "$LOG"