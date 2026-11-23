#!/usr/bin/env bash
echo '===== /data/stacks/ray/worker/.env ====='
cat /data/stacks/ray/worker/.env
echo '===== worker/compose.yaml ====='
cat /data/stacks/ray/worker/compose.yaml
echo '===== worker/Dockerfile ====='
cat /data/stacks/ray/worker/Dockerfile
echo '===== node-exporter 容器信息 ====='
docker inspect node-exporter --format 'Img={{.Config.Image}} NetworkMode={{.HostConfig.NetworkMode}} Restart={{.HostConfig.RestartPolicy.Name}} Ports={{json .HostConfig.PortBindings}}'
echo '--- node-exporter mounts ---'
docker inspect node-exporter --format '{{range .Mounts}}{{.Source}}->{{.Destination}};{{end}}'
echo '--- node-exporter cmd/args ---'
docker inspect node-exporter --format 'Cmd={{json .Config.Cmd}} Entrypoint={{json .Config.Entrypoint}}'
echo '--- node-exporter 由谁起(compose label) ---'
docker inspect node-exporter --format 'files={{index .Config.Labels "com.docker.compose.project.config_files"}} dir={{index .Config.Labels "com.docker.compose.project.working_dir"}} proj={{index .Config.Labels "com.docker.compose.project"}}'