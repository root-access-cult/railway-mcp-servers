"""Qiskit IBM Runtime MCP server with QPU-consuming tools disabled by default.

Set QISKIT_ALLOW_JOBS=true to enable run_sampler_tool and run_estimator_tool.
"""
import os

from qiskit_ibm_runtime_mcp_server import server

BLOCKED = ["run_sampler_tool", "run_estimator_tool"]

if os.getenv("QISKIT_ALLOW_JOBS", "").lower() not in ("1", "true", "yes"):
    for name in BLOCKED:
        server.mcp.local_provider.remove_tool(name)

if __name__ == "__main__":
    server.mcp.run(transport="stdio", show_banner=False)
