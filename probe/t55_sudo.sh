#!/usr/bin/env bash
echo "=== sudo -S whoami ==="
echo 'hdfs@100.com' | sudo -S -p '' whoami 2>&1
echo "sudo_rc=$?"
echo "=== os ==="
. /etc/os-release
echo "OS=$PRETTY_NAME ID=$ID VERSION=$VERSION_ID"