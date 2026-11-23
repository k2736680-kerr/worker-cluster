#!/usr/bin/env python3
# 在 155 上给 prometheus.yml 补 worker-05 目标（node 与 ray），幂等
import io, sys
p = "/data/stacks/prometheus/prometheus.yml"
with open(p, "r", encoding="utf-8") as f:
    t = f.read()

if "10.0.30.55:9100" in t:
    print("node_target_ALREADY")
else:
    anchor = '      - targets: ["10.0.30.54:9100"]\n        labels: {instance: worker-04, node: worker-04}\n'
    add = '      - targets: ["10.0.30.55:9100"]\n        labels: {instance: worker-05, node: worker-05}\n'
    assert t.count(anchor) == 1, "node anchor not unique/found"
    t = t.replace(anchor, anchor + add)
    print("node_target_ADDED")

if "10.0.30.55:18082" in t:
    print("ray_target_ALREADY")
else:
    anchor = '      - targets: ["10.0.30.54:18082"]\n        labels: {instance: worker-04, node: worker-04, ray_io_cluster: warehouse}\n'
    add = '      - targets: ["10.0.30.55:18082"]\n        labels: {instance: worker-05, node: worker-05, ray_io_cluster: warehouse}\n'
    assert t.count(anchor) == 1, "ray anchor not unique/found"
    t = t.replace(anchor, anchor + add)
    print("ray_target_ADDED")

with open(p, "w", encoding="utf-8", newline="") as f:
    f.write(t)
print("FILE_WRITTEN")