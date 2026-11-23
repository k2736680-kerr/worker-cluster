#!/usr/bin/env bash
# 测试 docker 镜像加速源连通性
mirrors="docker.1ms.run docker.m.daocloud.io dockerproxy.net hub.rat.dev docker.1panel.live docker.nju.edu.cn docker.xuanyuan.me registry.docker-cn.com hub-mirror.c.163.com"
for m in $mirrors; do
  code=$(curl -s -o /dev/null -m 8 -w "%{http_code}" "https://$m/v2/" 2>/dev/null)
  echo "$m -> $code"
done