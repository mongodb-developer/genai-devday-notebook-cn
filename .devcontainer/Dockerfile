# Single-container build for environments that can't run docker-compose
# (e.g. Tencent Cloud Studio). Bundles mongod+mongot (via mongodb-atlas-local),
# a portable Python/Jupyter, and Node.js (for the local MongoDB MCP server used
# by labs/ai-agents-lab.ipynb) into one image built on top of
# mongodb/mongodb-atlas-local, which has no general-purpose package manager
# (no dnf/apt), though it does bundle the MongoDB Database Tools and mongosh.

FROM debian:bookworm-slim AS python-builder
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates curl && rm -rf /var/lib/apt/lists/*
ARG TARGETARCH
RUN set -eux; \
    case "${TARGETARCH}" in \
      amd64) PBS_ARCH="x86_64-unknown-linux-gnu" ;; \
      arm64) PBS_ARCH="aarch64-unknown-linux-gnu" ;; \
      *) echo "unsupported arch: ${TARGETARCH}" >&2; exit 1 ;; \
    esac; \
    url=$(curl -fsSL https://api.github.com/repos/astral-sh/python-build-standalone/releases/latest \
      | grep -o "https://[^\"]*cpython-3\.11\.[0-9]*[^\"]*-${PBS_ARCH}-install_only\.tar\.gz" | head -n1); \
    curl -fsSL "$url" -o /tmp/python.tar.gz; \
    mkdir -p /opt; \
    tar -xzf /tmp/python.tar.gz -C /opt

FROM debian:bookworm-slim AS node-builder
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates curl xz-utils && rm -rf /var/lib/apt/lists/*
ARG TARGETARCH
RUN set -eux; \
    case "${TARGETARCH}" in \
      amd64) NODE_ARCH="x64" ;; \
      arm64) NODE_ARCH="arm64" ;; \
      *) echo "unsupported arch: ${TARGETARCH}" >&2; exit 1 ;; \
    esac; \
    version=$(curl -fsSL https://nodejs.org/dist/index.json | grep -o '"version":"v24\.[0-9]*\.[0-9]*"' | head -n1 | cut -d'"' -f4); \
    curl -fsSL "https://nodejs.org/dist/${version}/node-${version}-linux-${NODE_ARCH}.tar.xz" -o /tmp/node.tar.xz; \
    mkdir -p /opt/node; \
    tar -xJf /tmp/node.tar.xz -C /opt/node --strip-components=1

FROM mongodb/mongodb-atlas-local:8.0.18
USER root

# mongoimport/mongoexport/mongorestore/mongosh are already bundled in this
# base image (/usr/bin), so there's no need to install MongoDB Database
# Tools separately -- they're used directly below to seed the lab datasets.

COPY --from=python-builder /opt/python /opt/python
COPY --from=node-builder /opt/node /opt/node
RUN ln -s /opt/python/bin/python3 /usr/local/bin/python3 \
 && ln -s /opt/python/bin/python3 /usr/local/bin/python \
 && ln -s /opt/python/bin/pip3 /usr/local/bin/pip3 \
 && ln -s /opt/python/bin/pip3 /usr/local/bin/pip \
 && ln -s /opt/node/bin/node /usr/local/bin/node \
 && ln -s /opt/node/bin/npm /usr/local/bin/npm \
 && ln -s /opt/node/bin/npx /usr/local/bin/npx

# uid 1000 is already taken by the image's built-in "mongod" user.
RUN useradd -m -u 1001 -s /bin/bash vscode \
 && mkdir -p /workspaces && chown -R vscode:vscode /workspaces

COPY requirements.txt /tmp/requirements.txt
RUN pip3 install --no-cache-dir --upgrade pip \
 && pip3 install --no-cache-dir jupyterlab notebook -r /tmp/requirements.txt

COPY .devcontainer/start.sh /usr/local/bin/start.sh
RUN chmod +x /usr/local/bin/start.sh

ENV MONGODB_INITDB_ROOT_USERNAME=admin
ENV MONGODB_INITDB_ROOT_PASSWORD=mongodb
ENV HF_HOME=/tmp/huggingface

EXPOSE 8888 27017 3000
WORKDIR /workspaces
CMD ["/usr/local/bin/start.sh"]
