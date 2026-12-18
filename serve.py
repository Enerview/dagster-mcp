"""Serve the upstream dagster-mcp server over streamable-http.

Upstream `dagster_mcp.server.main()` only runs stdio, and `fastmcp run` cannot
import a server from an installed package, so this wrapper imports the
upstream FastMCP object and runs it with the HTTP transport. All Dagster
settings (DAGSTER_URL, DAGSTER_READ_ONLY, ...) are read by the upstream module.
"""

import os

from dagster_mcp.server import READ_ONLY, mcp


def main() -> None:
    host = os.environ.get("MCP_HOST", "0.0.0.0")
    port = int(os.environ.get("MCP_PORT", "8000"))
    path = os.environ.get("MCP_PATH", "/mcp")
    print(f"dagster-mcp: read_only={READ_ONLY} serving http://{host}:{port}{path}", flush=True)
    mcp.run(transport="http", host=host, port=port, path=path, show_banner=False)


if __name__ == "__main__":
    main()
