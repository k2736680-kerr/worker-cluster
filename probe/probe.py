# -*- coding: utf-8 -*-
"""SSH 登录 10.0.30.155 (kerr) 运行命令。用法:
    python probe.py "<shell command>"
连接失败或交互异常会打印错误。
"""
import sys
import paramiko

HOST = "10.0.30.155"
USER = "kerr"
PASS = "hdfs@100.com"

def run(cmd, t=90):
    c = paramiko.SSHClient()
    c.set_missing_host_key_policy(paramiko.AutoAddPolicy())
    c.connect(HOST, port=22, username=USER, password=PASS,
              timeout=20, banner_timeout=20, auth_timeout=20,
              allow_agent=False, look_for_keys=False)
    try:
        stdin, stdout, stderr = c.exec_command(cmd, timeout=t)
        out = stdout.read().decode("utf-8", "replace")
        err = stderr.read().decode("utf-8", "replace")
        print(out, end="")
        if err.strip():
            print("---STDERR---")
            print(err, end="")
    finally:
        c.close()

def put(local, remote):
    c = paramiko.SSHClient()
    c.set_missing_host_key_policy(paramiko.AutoAddPolicy())
    c.connect(HOST, port=22, username=USER, password=PASS,
              timeout=20, banner_timeout=20, auth_timeout=20,
              allow_agent=False, look_for_keys=False)
    try:
        sftp = c.open_sftp()
        sftp.put(local, remote)
        sftp.chmod(remote, 0o755)
        sftp.close()
        print("uploaded:", remote)
    finally:
        c.close()

if __name__ == "__main__":
    mode = sys.argv[1]
    if mode == "run":
        run(sys.argv[2])
    elif mode == "put":
        put(sys.argv[2], sys.argv[3])