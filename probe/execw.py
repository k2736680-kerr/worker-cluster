# -*- coding: utf-8 -*-
"""以 hadoop 连接任意 worker。用法:
    python execw.py <ip> run "<cmd>"
"""
import sys
import paramiko

U = "hadoop"
P = "hdfs@100.com"

def main():
    host = sys.argv[1]
    mode = sys.argv[2]
    if mode == "put":
        local, remote = sys.argv[3], sys.argv[4]
        c = paramiko.SSHClient()
        c.set_missing_host_key_policy(paramiko.AutoAddPolicy())
        c.connect(host, port=22, username=U, password=P, timeout=25,
                  banner_timeout=25, auth_timeout=25,
                  allow_agent=False, look_for_keys=False)
        try:
            sftp = c.open_sftp()
            sftp.put(local, remote)
            sftp.chmod(remote, 0o755)
            sftp.close()
            print("uploaded:", remote)
        finally:
            c.close()
        return
    cmd = sys.argv[3]
    c = paramiko.SSHClient()
    c.set_missing_host_key_policy(paramiko.AutoAddPolicy())
    c.connect(host, port=22, username=U, password=P, timeout=25,
              banner_timeout=25, auth_timeout=25,
              allow_agent=False, look_for_keys=False)
    try:
        _, stdout, stderr = c.exec_command(cmd, timeout=90)
        out = stdout.read().decode("utf-8", "replace")
        err = stderr.read().decode("utf-8", "replace")
        print(out, end="")
        if err.strip():
            print("---STDERR---", err, end="", sep="\n")
    finally:
        c.close()

if __name__ == "__main__":
    main()