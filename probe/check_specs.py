# -*- coding: utf-8 -*-
"""批量查询集群各节点 + 本地配置，用于对比。"""
import paramiko

CMD = (
    "echo '==HOST==' $(hostname); "
    "echo '==CPU=='; lscpu | grep -E 'Model name|^CPU\\(s\\)|Thread|Core|Socket' ; "
    "echo '==MEM=='; free -h | grep -E 'Mem|Swap'; "
    "echo '==DISK=='; lsblk -o NAME,SIZE,ROTA,TYPE | grep 'disk$'; "
    "echo '==LOAD=='; uptime"
)

NODES = [
    ("10.0.30.155", "kerr"),
    ("10.0.30.50",  "hadoop"),
    ("10.0.30.52",  "hadoop"),
    ("10.0.30.53",  "hadoop"),
    ("10.0.30.54",  "hadoop"),
    ("10.0.30.55",  "hadoop"),
]
PWD = "hdfs@100.com"

def run(host, user):
    c = paramiko.SSHClient()
    c.set_missing_host_key_policy(paramiko.AutoAddPolicy())
    try:
        c.connect(host, port=22, username=user, password=PWD, timeout=20,
                  banner_timeout=20, auth_timeout=20,
                  allow_agent=False, look_for_keys=False)
        _, out, err = c.exec_command(CMD, timeout=60)
        stdout = out.read().decode("utf-8", "replace")
        stderr = err.read().decode("utf-8", "replace")
        print(f"\n############ {host} ({user}) ############")
        print(stdout)
        if stderr.strip():
            print("--ERR--", stderr)
    finally:
        c.close()

if __name__ == "__main__":
    for ip, user in NODES:
        try:
            run(ip, user)
        except Exception as e:
            print(f"\n#### {ip} CONNECT FAIL: {e}")