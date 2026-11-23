# 用户租约调度层（User-Lease Scheduler）设计文档

> 目标：给 alcor 增加一层"用户级持久设备租约"，实现
> **创建自动化任务时自动分配空闲 Android 实例 → 同账号下次优先复用 → 按 last_active_at 超时回收并保留数据**。
> 一次到位、可扩展、不引入功能回归；所有改动按白话 commit 分步提交、可回退。

---

## 1. 现状与差距（基于代码审读）

### 已经存在的（复用它，不要重造）
| 能力 | 位置 |
|---|---|
| 提交任务自动挑空闲设备（FIFO + 在线宿主 + ready/healthy + 平台/能力匹配），选中后 `ready→reserved` | `alcor_device_farm/internal/repository/reservation.go` `LockNextAllocatablePending` / `ReserveForClaim` |
| alcor 发起设备预约（池/设备/能力/租约秒数/幂等键） | `alcor_server/internal/platform/android_executor.go` `farm.Reserve(...)` |
| 任务运行期间续租；worker 死亡/取消即释放 | `mobile_reservation.go` `maintainMobileReservation`；租约参数在 `mobile_runner_registry.go`（15min/续10min） |
| 设备生命周期状态机 + 自动恢复 | `alcor_device_farm/internal/domain/device.go`、`reconcile/service.go` |

**明确认知**：真正"挑机器"的是 **alcor_device_farm 的 reservation 逻辑，不是 Ray**。Ray 在 alcor 只做容量统计/当 runner 后端。改造落在 alcor 的新调度层，不把分配逻辑搬去 Ray。

### 缺口（本次要补的三块）
1. **用户级持久租约**：现在是"每次任务独立预约、跑完就释放"，没有"该 user_id 保有一台实例、下次优先复用"。
2. **按活跃度回收**：现在超时是预约 `expires_at`(15min)；需求是 `last_active_at` 空闲 1 小时 → 停实例 → 释放 → 清绑定。
3. **用户数据持久化**：回收只停实例不清数据；下次重新分配并恢复用户数据。

---

## 2. 目标架构

```
用户 / dafit 任务（带 user_id + 所需能力）
              │
              ▼
┌─────────────────────────────────────────────┐
│   新：User-Lease 调度层（alcor 内新增）       │
│  · ULC-Scheduler：分配 / 复用 / 绑定          │
│  · UserLeaseStore：user↔device 持久绑定 +心跳 │
│  · LeaseSweeper：后台定时扫描，超时回收        │
│  · UserDataStore：用户数据路径（回收不删）      │
└─────────────────────────────────────────────┘
              │ 复用现有 Reserve / 停止 / 释放 API
              ▼
   alcor_device_farm（不变：挑空闲、占用、生命周期）
              ▼
        Android 实例（真实设备 / 模拟器）
```

两层职责分离：alcor 只管"哪个用户该绑定哪台"，设备农场只管"哪台设备空闲、能否给"。

---

## 3. 新组件设计

### 3.1 `user_leases` 表（新增，持久化；**与设备/任务数据分库/分表**）
```sql
CREATE TABLE user_leases (
    user_id          TEXT NOT NULL,            -- 业务侧用户标识
    device_id        TEXT,                     -- 当前绑定的实例；NULL=无绑定
    host_id          TEXT,
    pool_id          TEXT,
    profile_ref      TEXT,                     -- 能力快照(JSON)，用于复用校验/重分配
    user_data_ref    TEXT,                     -- 用户数据句柄(路径/卷)，回收不删
    state            TEXT NOT NULL,            -- none|active|idle|recycling
    last_active_at   TIMESTAMP NOT NULL,
    created_at       TIMESTAMP NOT NULL,
    updated_at       TIMESTAMP NOT NULL,
    PRIMARY KEY (user_id)
);
CREATE INDEX idx_ul_sweep ON user_leases (state, last_active_at);
```
- `profile_ref`：本次任务所需能力快照（用于"同账号复用"时校验能力仍满足，及重分配时复刻）。
- `user_data_ref`：用户 Android 数据句柄；回收**只停实例不清这份数据**。
- 用户数据与实例分离，实例回收不影响数据（对应需求点 4）。

### 3.2 User-Lease 状态机（per user）
```
          分配成功                   回收开始
  no-lease ────────► active ──────────► recycling ────► no-lease(数据仍在)
      ▲                │                   ▲
      │  复用(有空闲)   │ 释放/删除         │ 周期续租/操作心跳
      └────────────────┴───────────────────┘
                   active ↔ (idle 保留待复用)
```
- `active`：该用户正占用一台实例（可运行任务、可复用）。
- `no-lease`：无绑定；重来就重新分配。
- `recycling`：已在回收中（防重复回收的中间态），完成后落回 no-lease。
- 迁移用 DB 条件更新（乐观锁：`state=recycling WHERE user_id=? AND last_active_at=?`）保证并发安全。

### 3.3 分配 / 复用流程（`ULC-Scheduler.Acquire(userID, caps)`）
1. 读 `user_leases`：若 `state=active` 且实例仍 `IsSchedulable` 且 `profile_ref` 满足能力 → **复用**（同账号优先），更新 `last_active_at=now`，直接返回该 device。
2. 否则走现有 `farm.Reserve(pool, device, caps, lease, idempotency)` 挑一台空设备；成功后**原子绑定** `user_id→(device, host, pool, profile, data_ref)`。
3. 事务中写入/更新 `user_leases`，失败即回滚，返回重试。
4. 不破坏旧路径：**无 user_id 的请求走原逻辑**，完全不受影响。

### 3.4 活跃心跳（`ULC-Scheduler.Touch(userID)`）
- 用户每次对承接其任务的 API 操作时调用，`UPDATE user_leases SET last_active_at=now WHERE user_id=?`。
- 复用 `mobile_runner_registry` 的租约续期机制作为兜底（现有 15min 续租不变，作为"运行中任务"的保护；用户活跃心跳作为"空闲超时"的按需更新）。

### 3.5 后台回收器（`LeaseSweeper`，周期任务）
- 周期（可配，默认 60s）扫描 `state=active/last_active_at < 阈值(默认1h)`。
- 逐个走条件更新 `active→recycling`（防并发重复回收）；抢到者执行：
  1. 调农场停止实例（复用现有 stop/释放 API）；
  2. 释放用于该实例的 reservation/Ray 资源，设备回到池子；
  3. **保留 `user_data_ref`，不删除**；
  4. 绑定清空 → 落回 `no-lease`（`device_id=NULL`）。
- 回收期间若有新任务进来，`Acquire` 见 `recycling` 视为无绑定、重分配。

### 3.6 用户数据持久化（`UserDataStore`）
- 策略：每个 user_id 独立数据句柄 `user_data_ref`；实例创建时把该句柄作为 Android 数据卷/快照挂载，回收时卸载但不删；下次分配把同一句柄挂到新实例 = 恢复用户数据。
- 具体实现（挂卷 vs 快照 vs 同步）在落地时按 alcor_device_farm 现有模拟器管理方式选一种，文档只约束"回收不删数据、可迁移到新实例"这一契约。

---

## 4. 配置项（放现有 config，全部带默认值）
- `scheduler.user_lease.idle_timeout` 默认 `1h`
- `scheduler.user_lease.sweep_interval` 默认 `60s`
- `scheduler.user_lease.enabled` 默认 `true`（**一键开关，出问题立即关回旧路径，不回退代码**）

---

## 5. 兼容性与防回归
- 新层完全加在现有分配路径**之前**，带 user_id 才启用；无 user_id 走旧逻辑。
- alcor_device_farm 状态机、android_executor 的 Reserve、租约续期一概**不删不改**，只在其上调用。
- `enabled=false` 即退回现状，零副作用。

---

## 6. 改动文件清单（预估）
| 文件 | 动作 |
|---|---|
| userlease 包（迁移 SQL + store 方法） | 新增 |
| userscheduler/scheduler.go（Acquire/Touch） | 新增 |
| userscheduler/sweeper.go（周期回收） | 新增 |
| userscheduler/userdatastore.go（数据句柄） | 新增 |
| android 分配入口接入 ULC-Scheduler（前置层） | 修改（小） |
| 用户操作 API 接入 `Touch` 心跳 | 修改（小） |
| 配置注册 | 修改（小） |
| 测试：分配/复用/回收/并发 | 新增 |

---

## 7. 分步提交计划（白话 commit，每步可独立回退）
按"先加结构、再逻辑、再心跳、再回收、再接入口、再测试"顺序，每步一个 commit：

1. `feat: 新增 user_leases 表与存取方法` —— 纯新增结构，回退零风险
2. `feat: 新增用户租约调度层：分配与同账号复用` —— 核心逻辑，含事务/乐观锁
3. `feat: 用户操作实时更新活跃时间(last_active_at)` —— 心跳接入
4. `feat: 后台扫描器：空闲超时回收实例并保留用户数据` —— 回收闭环
5. `feat: 将用户租约调度接入现有设备分配入口，并加开关配置` —— 联通用 enabled 开关
6. `test: 补分配/复用/回收/并发单测与迁移` —— 验证禁回归
> 每个 commit 用上述直白描述，需回退时按 commit 粒度 revert，不影响上一功能。

---

## 8. 验收清单
- [ ] 带 user_id 的任务自动分配空闲实例并绑定
- [ ] 同账号再次访问复用同一实例（在空闲时）
- [ ] 操作更新 last_active_at；空闲超 1h 被回收
- [ ] 回收后实例停止、资源释放、设备回池；**用户数据仍在**
- [ ] 收回后重新访问能重分配并恢复该用户数据
- [ ] 无 user_id 请求行为与改造前完全一致
- [ ] `enabled=false` 一键回到旧路径
- [ ] 并发分配/回收无竞态（条件更新/乐观锁）