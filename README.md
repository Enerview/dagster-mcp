# dagster-mcp

Container image for a **read-only** [Model Context Protocol](https://modelcontextprotocol.io)
server for Enerview's Dagster instances.

It packages the upstream [fabdendev/dagster-mcp](https://github.com/fabdendev/dagster-mcp)
(PyPI `dagster-mcp`, MIT) unmodified and serves it over streamable-http.
`serve.py` is a small wrapper: upstream `main()` only runs stdio, and `fastmcp run`
cannot import a server from an installed package.

Image: `ghcr.io/enerview/dagster-mcp`, built by `.github/workflows/docker-publish.yml`
on every push to `main`. Deploy the immutable `sha-<commit>` tag, never `latest`.
Deployment lives in `Enerview/infrastructure-as-code` (`charts/dagster-mcp`).

## Configuration

| Variable | Default | Meaning |
|---|---|---|
| `DAGSTER_URL` | `http://localhost:3000` | Dagster webserver base URL; the server calls `<DAGSTER_URL>/graphql`. |
| `DAGSTER_READ_ONLY` | `true` | When `true`, the write tools are not registered at all. |
| `DAGSTER_API_TOKEN` | empty | Optional bearer token (Dagster+). |
| `DAGSTER_EXTRA_HEADERS` | empty | Optional JSON object of extra HTTP headers. |
| `DAGSTER_ENVS` / `DAGSTER_DEFAULT_ENV` | empty | Optional multi-instance mode (see upstream README). |
| `MCP_HOST` | `0.0.0.0` | Bind address. |
| `MCP_PORT` | `8000` | Listen port. |
| `MCP_PATH` | `/mcp` | Streamable-http endpoint path. |

## Read-only design

Use two layers so a misconfiguration in one still cannot change Dagster:

1. Point `DAGSTER_URL` at a Dagster webserver started with `dagster-webserver --read-only`
   (dagster-core chart: `dagsterWebserver.enableReadOnly: true`). Its GraphQL API refuses
   mutations.
2. Keep `DAGSTER_READ_ONLY=true` (image default). With it, `tools/list` returns 17 read
   tools (runs, run logs, assets, jobs, schedules, sensors, backfills, code locations,
   instance status); the 10 write tools (`launch_job`, `launch_job_with_partitions`,
   `materialize_assets`, `backfill_assets`, `terminate_run`, `reload_code_location`,
   `start_schedule`, `stop_schedule`, `start_sensor`, `stop_sensor`) do not exist.

The server has no authentication of its own. Expose it only behind an authenticating
gateway (Enerview: Pomerium MCP gateway) and a source-IP-restricted origin.

## Local run

```bash
docker build -t dagster-mcp .
docker run --rm -p 8000:8000 -e DAGSTER_URL=http://host.docker.internal:3000 dagster-mcp
```

## Bumping dagster-mcp

Edit the pin in `requirements.in`, then regenerate the hashed lock:

```bash
uv pip compile requirements.in --python-version 3.12 \
  --python-platform x86_64-unknown-linux-gnu --generate-hashes -o requirements.txt
```

## License

The upstream dagster-mcp is MIT licensed, Copyright (c) 2026 Fabio; see `NOTICE`.
