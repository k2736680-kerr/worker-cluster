#!/usr/bin/env bash
cd /data/stacks/ray/worker || exit 9
LOG=/tmp/ray_build.log
echo "=========== build start $(date) ===========" > "$LOG"
docker build -t ray-cluster:2.58.0-py311-cpu . >> "$LOG" 2>&1
echo "=========== build end rc=$? $(date) ===========" >> "$LOG"