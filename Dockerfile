FROM python:3.13-slim

RUN apt-get update && apt-get install -y --no-install-recommends \
      nodejs npm catatonit ca-certificates \
    && rm -rf /var/lib/apt/lists/*

RUN pip install --no-cache-dir \
      mcp-proxy \
      mcp-server-fetch \
      qiskit-mcp-server \
      qiskit-docs-mcp-server \
      qiskit-ibm-runtime-mcp-server

RUN npm install -g \
      @modelcontextprotocol/server-memory \
      @modelcontextprotocol/server-sequential-thinking

COPY runtime_guarded.py /opt/runtime_guarded.py

# Unprivileged user: the entrypoint chowns the (root-owned) volume, then drops to it
RUN useradd --system --create-home --shell /usr/sbin/nologin mcp \
    && mkdir -p /data/memory && chown -R mcp:mcp /data

COPY --chmod=755 entrypoint.sh /entrypoint.sh
COPY servers.json /default-servers.json

ENTRYPOINT ["/entrypoint.sh"]
