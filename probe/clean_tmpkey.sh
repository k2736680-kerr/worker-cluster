#!/usr/bin/env bash
IM="postgres:17-alpine"
docker run --rm -v /tmp:/t --entrypoint sh "$IM" -c 'rm -f /t/kerr_id_ed25519; echo cleaned; ls -l /t/kerr_id_ed25519 2>&1'