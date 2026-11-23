#!/usr/bin/env bash
# 启动后台任务并完全脱离 ssh 会话，立即返回
mkdir -p /home/hadoop/.docker/cli-plugins
setsid nohup bash /tmp/bg_build.sh < /dev/null > /dev/null 2>&1 &
echo "build_pid=$!"
setsid nohup bash -c 'curl -fsSL -o /home/hadoop/.docker/cli-plugins/docker-compose https://github.com/docker/compose/releases/latest/download/docker-compose-linux-x86_64; chmod +x /home/hadoop/.docker/cli-plugins/docker-compose; echo COMPOSE_DL_DONE rc=$? > /tmp/dl.log' < /dev/null > /dev/null 2>&1 &
echo "dl_pid=$!"
echo LAUNCHED