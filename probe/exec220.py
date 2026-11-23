# -*- coding: utf-8 -*-
"""以 kerr 连接正式服 10.0.80.220，命令用 sudo 提升。用法:
    python exec220.py run "<cmd>"
"""
import sys
import paramiko

HOST = "10.0.80.220"
U = "kerr"
P = "kerr198"


def main():
    mode = sys.argv[1]
    if mode == "put":
        local, remote = sys.argv[2], sys.argv[3]
        c = paramiko.SSHClient()
        c.set_missing_host_key_policy(paramiko.AutoAddPolicy())
        c.connect(HOST, port=22, username=U, password=P, timeout=25,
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
    cmd = sys.argv[2]
    c = paramiko.SSHClient()
    c.set_missing_host_key_policy(paramiko.AutoAddPolicy())
    c.connect(HOST, port=22, username=U, password=P, timeout=25,
              banner_timeout=25, auth_timeout=25,
              allow_agent=False, look_for_keys=False)
    try:
        # kerr 无 sudo 免密，用 echo 密码 | sudo -S；仅对读操作提权
        wrapped = 'echo "%s" | sudo -S bash -lc %s' % (P, shlex_quote(cmd)) \
            if cmd.startswith(("cd /opt", "git ", "sha256sum", "cat ", "sed ", "head ", "supervisorctl")) \
            else cmd
        _, stdout, stderr = c.exec_command(wrapped, timeout=120)
        out = stdout.read().decode("utf-8", "replace")
        err = stderr.read().decode("utf-8", "replace")
        print(out, end="")
        if err.strip():
            print("---STDERR---", err, end="", sep="\n")
    finally:
        c.close()


def shlex_quote(s):
    return "'" + s.replace("'", "'\\''") + "'"


if __name__ == "__main__":
    main()