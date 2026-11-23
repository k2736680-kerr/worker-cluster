# 新增/纳管 Ray 计算 Worker 节点 SOP

> 用途：把一台新服务器（Ubuntu 24.04）接入 `10.0.30.155`(nuc, 主控) 的 warehouse 计算集群，与现有 worker-01~04 一致。
> 适用账号约定：**主控走 kerr**（无 sudo，用 docker root 提权）；**各 worker 用 hadoop**（免密 sudo 需要 `echo 密码 | sudo -S`，密码 `hdfs@100.com`）。

## 0. 前置信息（拿到新节点的 IP 后确认）

- 目标 IP：`<NODE_IP>`
- 主控 head：`10.0.30.155`，Ray GCS 端口 `6379`
- 参考节点（配置样板）：`worker-01` = `10.0.30.50`（hadoop）
- 主控到节点的免费质通道存在两类：
  - 集群管理免密：155 的 `/home/hadoop/.ssh/config` + `~/.ssh/id_ed25519`，账号 hadoop
  - **注意：kerr 名下没有任何私钥**，kerr 无法免密连 worker，别用 kerr 测免密

## 1. 免密管理通道（155 → 新节点）

目标：155 上以 hadoop 执行 `ssh <name>` 免密。

1. 读 155 上 hadoop 公钥（kerr 无权限，用 docker root 读）：
   ```bash
   python probe\probe.py run "docker run --rm -v /home/hadoop/.ssh/id_ed25519.pub:/src/pub:ro --entrypoint cat postgres:17-alpine /src/pub"
   ```
2. 把该公钥追加到新节点 hadoop 的 `~/.ssh/authorized_keys`（首次用密码 `hdfs@100.com` 登录装）：见 `probe/exec55.py` 的 `installkey` 模式（先 `mkdir -p ~/.ssh; chmod 700; touch authorized_keys; chmod 600`，再**幂等** `grep -qF ... || echo ... >>`）。
3. 在 155 的 `/home/hadoop/.ssh/config` 追加别名（kerr 无权限，用 docker root 追加并还原属主 hadoop uid=1001、权限 600）：
   ```
   Host worker-05
       HostName <NODE_IP>
       User hadoop
       IdentityFile ~/.ssh/id_ed25519
       IdentitiesOnly yes
   ```
4. 验证：155 上 `ssh -i /home/hadoop/.ssh/id_ed25519 -o IdentitiesOnly=yes hadoop@<NODE_IP> hostname` 免密成功。

## 2. 部署 Ray worker + node-exporter

标准部署 = 目录 `/data/stacks/ray/worker/`，compose 项目 `ray-worker`（两个 service：node-exporter + ray-worker）。

文件（本地样板在 `d:\AutoTestTools\Projects\worker-集群\probe\ray-worker\`）：
- `Dockerfile`：基于 `rayproject/ray:2.58.0-py311-cpu`，叠加 node 22 + `@earendil-works/pi-coding-agent@0.84.3` + pip 依赖（ray[all], clickhouse-connect, google-cloud-bigquery, psycopg, pyarrow, pyyaml），USER ray。
- `compose.yaml`：`ray-worker` service 的 `command` 里关键项：
  `ray start --address=<HEAD>:6379 --node-ip-address=<NODE_IP> --node-manager-port=18080 --object-manager-port=18081 --metrics-export-port=18082 --min-worker-port=24000 --max-worker-port=24199 --num-cpus=<N> --resources={"pi_agent":3} ...`；host 网络；`restart: unless-stopped`。
- `.env`（要点，资源值照 worker-01 抄）：
  ```
  RAY_VERSION=2.58.0
  RAY_IMAGE=ray-cluster:2.58.0-py311-cpu
  RAY_NODE_NAME=worker-N          # 唯一
  RAY_NODE_IP=<NODE_IP>
  RAY_HEAD_IP=10.0.30.155
  RAY_CONTAINER_CPUS=11.0
  RAY_CONTAINER_MEMORY=14g
  RAY_NUM_CPUS=10
  RAY_NUM_GPUS=0
  RAY_SHM_SIZE=4gb
  RAY_OBJECT_STORE_MEMORY=3221225472
  ```
- `.dockerignore`、`.env.example` 非必需（compose 不依赖）。

执行（hadoop 权限；目录不可写时用 docker root `mkdir -p` + `chown -R 1001:1001`）：
```bash
# 上传 5 个文件到 /data/stacks/ray/worker/
python probe\execw.py <IP> put <local> <remote>
# 构建（基镜像已拉、主要叠加 npm/pip，可能几分钟；用 nohup 后台 + 轮询镜像，避免 pty 挂死）
cd /data/stacks/ray/worker && nohup docker compose build > /tmp/raybuild.log 2>&1 &
# 轮询直到 docker images 出现 ray-cluster:2.58.0-py311-cpu
docker compose up -d
```
验证：`docker ps` 出现 `node-exporter` 与容器 `worker-N`；`ss -ltn` 见 `9100` 与 `18082`；主控 155 `docker exec ray-head ray status` 节点 5→6（资源增量 num_cpus + pi_agent 3 对上即入群）。

## 3. 安装 clickhouse（与 worker-01 一致）

版本 `26.6.1.1193`，apt 源 `/etc/apt/sources.list.d/clickhouse.list`：
`deb [signed-by=/usr/share/keyrings/clickhouse-keyring.gpg arch=amd64] https://packages.clickhouse.com/deb stable main`
```bash
echo hdfs@100.com | sudo -S apt-get update
echo hdfs@100.com | sudo -S apt-get install -y clickhouse-server=26.6.1.1193 clickhouse-common-static=26.6.1.1193 clickhouse-client=26.6.1.1193
```
**对齐 worker-01 的网络/指标端口**：0.0.0.0 监听与 Prometheus 9363 端口来自 `/etc/clickhouse-server/config.d/` 覆盖文件（默认 config.xml 是回环+无 9363）：
- `10-warehouse-network.xml`：`<listen_host>0.0.0.0</listen_host>`、interserver `<NODE_IP>:9009`、`<max_connections>4096</max_connections>`
- `91-prometheus.xml`：`<prometheus><endpoint>/metrics</endpoint><port>9363</port>...</prometheus>`
> 一律以 worker-01 的 `/etc/clickhouse-server/config.d/` 为基准逐项对齐，改前先 `cp ... .bak`。

```bash
echo hdfs@100.com | sudo -S systemctl enable --now clickhouse-server
echo hdfs@100.com | sudo -S systemctl restart clickhouse-server
ss -ltn | grep -aE '9363|9000'   # 期望 0.0.0.0:9000 与 0.0.0.0:9363
```

## 4. 监控注册（155 侧）

- 155 `/etc/hosts` 追加 `10.0.30.55 worker-05`（kerr 无 sudo，用 docker root 追加并保权限）。
- 155 的 prometheus 配置给新节点补 3 个 target：`node-exporter:9100`、`ray:18082`、`clickhouse:9363`，写法与其它 worker 相同，改完重载。目标就位、服务未起会触发 `Instance down` 告警（**是部署期假警，非节点宕机**）。

## 5. 排障要点（踩过的坑）

- **clickhouse `apt install` 卡死**：postinst 里的 `clickhouse install` 进程 `S 0%CPU` 睡眠，多为**挂在已死的 pty / debconf**（SSH 会话被中断所致），不是网络、不是死机。解法：`script -qec ... /dev/null` 提供 tty、`DEBIAN_FRONTEND=noninteractive`、`NEEDRESTART_MODE=a`；必要时 kill 该链并用 `dpkg --configure -a` 收尾。**禁止** `dpkg --abort`/手改状态/删包。
- **kerr 无 sudo、无免密**：所有 root 操作在 worker 上用 `echo 密码 | sudo -S`；在 155 上用 docker root 挂载（`docker run --rm -v /:/host:rw --entrypoint sh <镜像> -c '...'`）。
- **新增节点免密权限**：装公钥前确保 `~/.ssh` 700、`authorized_keys` 600；config 追加后还原属主 hadoop、权限 600。
- **别动业务容器**：.55 上的 alcor 模拟器容器是既有业务，增删节点时不要停/删。
- **PowerShell 引号坑**：跨 PowerShell→paramiko 传嵌套引号的命令会坏，一律把逻辑写成本地 `.sh`，用 `put` 上传再 `bash` 执行。

## 6. 完成后自查清单

- [ ] 155 `ssh worker-N hostname` 免密 OK
- [ ] .55 `ss -ltn` 见 `9100 / 18082 / 9363 / 9000`
- [ ] `docker ps`：node-exporter 与 worker-N 均 Up（worker-N healthy）
- [ ] 155 `docker exec ray-head ray status` 节点数 +1（CPU/pi_agent 增量对上）
- [ ] clickhouse 部署在 `config.d` 覆盖文件而非手改主 config
- [ ] alcor/既有业务容器未动
- [ ] prometheus 对 .55 三个目标可抓、告警消失