#!/usr/bin/env bash
# .55 复刻 worker-01 clickhouse config.d，改节点 IP；启用并启动服务
PW='hdfs@100.com'
cd /etc/clickhouse-server/config.d
sudo() { echo "$PW" | sudo -S -p '' "$@"; }

write_file() { # name owner mode content
  local name="$1" owner="$2" mode="$3"; shift 3
  sudo tee "$name" > /dev/null
  sudo chown "$owner" "$name"
  sudo chmod "$mode" "$name"
}

# 10-network
cat > /tmp/10-network.xml <<'EOF'
<clickhouse>
    <listen_host>0.0.0.0</listen_host>
    <interserver_http_host>10.0.30.55</interserver_http_host>
    <interserver_http_port>9009</interserver_http_port>
    <max_connections>4096</max_connections>
</clickhouse>
EOF
sudo cp /tmp/10-network.xml 10-warehouse-network.xml
sudo chown clickhouse:clickhouse 10-warehouse-network.xml; sudo chmod 640 10-warehouse-network.xml

# 20-cluster (与 worker-01 集群定义一致)
cat > /tmp/20-cluster.xml <<'EOF'
<clickhouse>
    <remote_servers>
        <warehouse>
            <secret>e9abe60ee0a2cc04a044abf8289c65bfec504565683b7e8a9da461749679c138</secret>
            <shard>
                <internal_replication>false</internal_replication>
                <replica><host>10.0.30.50</host><port>9000</port></replica>
            </shard>
            <shard>
                <internal_replication>false</internal_replication>
                <replica><host>10.0.30.52</host><port>9000</port></replica>
            </shard>
            <shard>
                <internal_replication>false</internal_replication>
                <replica><host>10.0.30.53</host><port>9000</port></replica>
            </shard>
            <shard>
                <internal_replication>false</internal_replication>
                <replica><host>10.0.30.54</host><port>9000</port></replica>
            </shard>
        </warehouse>
    </remote_servers>
    <zookeeper>
        <node index="1"><host>10.0.30.50</host><port>9181</port></node>
        <node index="2"><host>10.0.30.52</host><port>9181</port></node>
        <node index="3"><host>10.0.30.53</host><port>9181</port></node>
    </zookeeper>
    <distributed_ddl>
        <path>/clickhouse/task_queue/ddl</path>
    </distributed_ddl>
</clickhouse>
EOF
sudo cp /tmp/20-cluster.xml 20-warehouse-cluster.xml
sudo chown clickhouse:clickhouse 20-warehouse-cluster.xml; sudo chmod 640 20-warehouse-cluster.xml

# 30-macros
cat > /tmp/30-macros.xml <<'EOF'
<clickhouse>
    <macros>
        <cluster>warehouse</cluster>
        <shard>05</shard>
        <replica>01</replica>
    </macros>
</clickhouse>
EOF
sudo cp /tmp/30-macros.xml 30-warehouse-macros.xml
sudo chown clickhouse:clickhouse 30-warehouse-macros.xml; sudo chmod 640 30-warehouse-macros.xml

# 40-memory
cat > /tmp/40-memory.xml <<'EOF'
<clickhouse>
    <max_server_memory_usage_to_ram_ratio>0.75</max_server_memory_usage_to_ram_ratio>
    <mark_cache_size>1073741824</mark_cache_size>
    <uncompressed_cache_size>0</uncompressed_cache_size>
    <max_concurrent_queries>32</max_concurrent_queries>
</clickhouse>
EOF
sudo cp /tmp/40-memory.xml 40-warehouse-memory.xml
sudo chown clickhouse:clickhouse 40-warehouse-memory.xml; sudo chmod 640 40-warehouse-memory.xml

# 90-logs-ttl
cat > /tmp/90-logs.xml <<'EOF'
<clickhouse>
    <query_log>
        <ttl>event_date + INTERVAL 30 DAY DELETE</ttl>
    </query_log>
    <query_thread_log>
        <ttl>event_date + INTERVAL 30 DAY DELETE</ttl>
    </query_thread_log>
    <query_views_log>
        <ttl>event_date + INTERVAL 30 DAY DELETE</ttl>
    </query_views_log>
    <error_log>
        <ttl>event_date + INTERVAL 30 DAY DELETE</ttl>
    </error_log>
    <trace_log>
        <ttl>event_date + INTERVAL 7 DAY DELETE</ttl>
    </trace_log>
    <part_log>
        <ttl>event_date + INTERVAL 7 DAY DELETE</ttl>
    </part_log>
    <background_schedule_pool_log>
        <ttl>event_date + INTERVAL 7 DAY DELETE</ttl>
    </background_schedule_pool_log>
    <text_log>
        <ttl>event_date + INTERVAL 7 DAY DELETE</ttl>
    </text_log>
    <metric_log>
        <ttl>event_date + INTERVAL 7 DAY DELETE</ttl>
    </metric_log>
    <query_metric_log>
        <ttl>event_date + INTERVAL 7 DAY DELETE</ttl>
    </query_metric_log>
    <asynchronous_metric_log>
        <ttl>event_date + INTERVAL 7 DAY DELETE</ttl>
    </asynchronous_metric_log>
</clickhouse>
EOF
sudo cp /tmp/90-logs.xml 90-system-logs-ttl.xml
sudo chown root:root 90-system-logs-ttl.xml; sudo chmod 644 90-system-logs-ttl.xml

# 91-prometheus
cat > /tmp/91-prom.xml <<'EOF'
<clickhouse>
    <prometheus>
        <endpoint>/metrics</endpoint>
        <port>9363</port>
        <metrics>true</metrics>
        <events>true</events>
        <asynchronous_metrics>true</asynchronous_metrics>
    </prometheus>
</clickhouse>
EOF
sudo cp /tmp/91-prom.xml 91-prometheus.xml
sudo chown root:root 91-prometheus.xml; sudo chmod 644 91-prometheus.xml

echo "configd_files:"; sudo ls -la /etc/clickhouse-server/config.d
echo "=== enable+start ==="
sudo systemctl enable clickhouse-server 2>&1 | tail -2
sudo systemctl restart clickhouse-server
sleep 8
echo "=== status ==="
sudo systemctl is-active clickhouse-server
sudo ss -ltnp 2>/dev/null | grep -aE '9363|9000|8123 '
echo "=== version ==="
sudo -S -p '' clickhouse-server --version 2>/dev/null || clickhouse-server --version
echo "CFG_DONE"