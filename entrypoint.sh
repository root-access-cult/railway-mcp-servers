#!/bin/sh

PORT="${PORT:-8080}"
CONFIG_FILE="${MCP_CONFIG_FILE:-/default-servers.json}"

# Fail closed: never serve the gateway without inbound authentication.
if [ -z "${MCP_PROXY_AUTH_TOKEN}" ]; then
  echo "FATAL: MCP_PROXY_AUTH_TOKEN is not set; refusing to start an unauthenticated gateway." >&2
  exit 1
fi

# Volume mounts are root-owned: fix ownership (non-fatal), then drop root below
mkdir -p /data/memory
chown -R mcp:mcp /data 2>/dev/null || true
chmod 700 /data/memory 2>/dev/null || true

echo "Starting MCP Proxy Gateway"
echo "  Port: ${PORT}"
echo "  Config: ${CONFIG_FILE}"
echo ""

echo "Endpoints:"
echo "  Status:  http://0.0.0.0:${PORT}/status (Bearer token required)"

# Parse server names from config and print endpoints (non-fatal)
if command -v python3 > /dev/null 2>&1; then
  GATEWAY_PORT="${PORT}" python3 -c "
import json, os
port = os.environ['GATEWAY_PORT']
with open('${CONFIG_FILE}') as f:
    cfg = json.load(f)
for name in cfg.get('mcpServers', {}):
    print(f'  {name}:  http://0.0.0.0:{port}/servers/{name}/sse')
" 2>/dev/null || true
fi

echo ""
echo "Starting proxy..."

# Trust the Railway public domain as Host (mcp-proxy rejects unknown Hosts)
set -- --host 0.0.0.0 --port "${PORT}" --named-server-config "${CONFIG_FILE}" --pass-environment
[ -n "${RAILWAY_PUBLIC_DOMAIN}" ] && set -- "$@" --allowed-host "${RAILWAY_PUBLIC_DOMAIN}"
[ -n "${MCP_ALLOWED_HOST}" ] && set -- "$@" --allowed-host "${MCP_ALLOWED_HOST}"
# CORS is off unless MCP_ALLOW_ORIGIN is set to a specific origin (native clients send no Origin)
if [ -n "${MCP_ALLOW_ORIGIN}" ] && [ "${MCP_ALLOW_ORIGIN}" != "*" ]; then
  set -- "$@" --allow-origin "${MCP_ALLOW_ORIGIN}"
fi

# MCP_PROXY_AUTH_TOKEN (read by mcp-proxy from the env) is stripped from child servers
exec setpriv --reuid=mcp --regid=mcp --init-groups catatonit -- mcp-proxy "$@"
