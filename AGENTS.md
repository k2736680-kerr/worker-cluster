# Worker 集群（Ray / warehouse）· Agent 持久记忆

> 本地文档与 probe 脚本；**尚无独立 GitHub 仓**（`~/AutoTestTools/Projects/worker-集群`）

## 是什么

魔样 **warehouse 计算集群**运维笔记与远程执行探针：在 `10.0.30.155`（nuc）纳管 Ray worker、ClickHouse、Prometheus 等。样板 compose 在 `probe/ray-worker/`。

## 关键文件

| 路径 | 作用 |
|------|------|
| `新增worker节点SOP.md` | 新 Ubuntu worker 接入步骤（权威） |
| `probe/probe.py`、`probe/execw.py`、`probe/exec55.py` | 经 155/docker 远程执行 |
| `probe/ray-worker/` | Dockerfile、compose.yaml、`.env` 模板 |
| `_farm_config.yaml` | 农场相关配置索引 |
| `alcor_user_lease_design.md` | 与 Alcor 租约设计交叉引用 |

## 集群要点（无密文）

- Ray head：`10.0.30.155:6379`；参考节点 worker-01 = `10.0.30.50`。worker-06 = `10.0.30.7`（原 `.171`）。目标 remap：01→.2 … 05→.6（待切）。
- 155 上 **hadoop** 有集群 SSH 配置；**kerr** 不能代 hadoop 测免密（见 SOP）。
- 部署目录惯例：`/data/stacks/ray/worker/`，compose 项目 `ray-worker`。
- 口令、sudo 密码、具体密钥内容**只在 SOP/本机 Secrets**，禁止写入 AGENTS 或 git。

## 怎么用在 Windows 维护机

```bash
cd ~/AutoTestTools/Projects/worker-集群
python probe/probe.py run "<remote cmd>"   # 按 probe 文档
```

`probe/ray-worker/.env` 为本地样板，含节点 IP/资源占位；上机后按 worker-01 对齐，勿盲提交流程中的真实 `.env`。

## 勿动

- 未经 SOP 不要在 155/worker 上改 ClickHouse `config.d`（改前 `cp ... .bak`，以 worker-01 为准）。
- `probe/.env` 与 `cookies.txt` 等可能含会话痕迹，勿提交。

## Mac 注意

- Python probe 与 OS 无关；SSH 到 155 用 `~/AutoTestTools/Secrets/Ssh/` 中本机密钥（名称见 jenkins 仓 `访问凭据` 文档结构，不含值）。

## 先读

- `新增worker节点SOP.md`