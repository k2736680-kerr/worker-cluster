# -*- coding: utf-8 -*-
"""通过 hadoop 密码操作 10.0.30.55。用法:
    python exec55.py run "<cmd>"
读取 155 上 hadoop 公钥并幂等安装到 .55 authorized_keys:
    python exec55.py installkey
"""
import sys
import paramiko

H55 = "10.0.30.55"
U = "hadoop"
P = "hdfs@100.com"
PUB = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIF6b5oqtaa6VsyKBAyifq4b1B/Dw54j09DMWV/midQ/N hadoop"

def conn():
    c = paramiko.SSHClient()
    c.set_missing_host_key_policy(paramiko.AutoAddPolicy())
    c.connect(H55, port=22, username=U, password=P, timeout=25,
              banner_timeout=25, auth_timeout=25,
              allow_agent=False, look_for_keys=False)
    return c

def run_cmd(c, cmd, t=60):
    _, stdout, stderr = c.exec_command(cmd, timeout=t)
    out = stdout.read().decode("utf-8", "replace")
    err = stderr.read().decode("utf-8", "replace")
    print(out, end="")
    if err.strip():
        print("---STDERR---", err, end="", sep="\n")

def main():
    mode = sys.argv[1]
    c = conn()
    try:
        if mode == "run":
            run_cmd(c, sys.argv[2])
        elif mode == "installkey":
            run_cmd(c, "echo '--- whoami/hostname ---'; whoami; hostname; "
                       "echo '--- .ssh dir ---'; ls -la ~/.ssh 2>&1; "
                       "echo '--- ensure pubkey installed ---'; "
                       "mkdir -p ~/.ssh; chmod 700 ~/.ssh; touch ~/.ssh/authorized_keys; chmod 600 ~/.ssh/authorized_keys; "
                       "grep -qF '"+PUB+"' ~/.ssh/authorized_keys && echo 'ALREADY_PRESENT' || (echo '"+PUB+"' >> ~/.ssh/authorized_keys; echo 'KEY_APPENDED'); "
                       "echo '--- resulting authorized_keys comments ---'; "
                       "awk '{$1=\"\";$2=\"\";print}' ~/.ssh/authorized_keys; "
                       "echo '--- file perms ---'; ls -l ~/.ssh/authorized_keys")
    finally:
        c.close()

if __name__ == "__main__":
    main()