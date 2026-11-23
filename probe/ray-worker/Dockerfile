ARG RAY_VERSION=2.58.0
FROM rayproject/ray:${RAY_VERSION}-py311-cpu

ARG RAY_VERSION
ARG NODE_VERSION=22.19.0
ARG PI_VERSION=0.84.3

USER root

RUN apt-get update \
    && apt-get install --yes --no-install-recommends ca-certificates curl xz-utils \
    && curl -fsSLO "https://nodejs.org/dist/v${NODE_VERSION}/node-v${NODE_VERSION}-linux-x64.tar.xz" \
    && curl -fsSLO "https://nodejs.org/dist/v${NODE_VERSION}/SHASUMS256.txt" \
    && grep " node-v${NODE_VERSION}-linux-x64.tar.xz$" SHASUMS256.txt | sha256sum --check --strict \
    && tar -xJf "node-v${NODE_VERSION}-linux-x64.tar.xz" -C /usr/local --strip-components=1 \
    && npm install --global "@earendil-works/pi-coding-agent@${PI_VERSION}" \
    && python -m pip install \
    --no-cache-dir \
    --disable-pip-version-check \
    "ray[all]==${RAY_VERSION}" \
    "clickhouse-connect==1.7.2" \
    "google-auth==2.56.0" \
    "google-cloud-bigquery==3.42.2" \
    "psycopg[binary]==3.2.9" \
    "pyarrow==25.0.1" \
    "pyyaml==6.0.3" \
    && mkdir -p /ray/home /ray/tmp /ray/spill \
    && chown -R ray:users /ray \
    && rm -f "node-v${NODE_VERSION}-linux-x64.tar.xz" SHASUMS256.txt \
    && rm -rf /var/lib/apt/lists/* /root/.npm

ENV PYTHONUNBUFFERED=1 \
    PYTHONDONTWRITEBYTECODE=1 \
    RAY_USAGE_STATS_ENABLED=0

USER ray
WORKDIR /workspace