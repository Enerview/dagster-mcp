# syntax=docker/dockerfile:1
# Read-only Dagster MCP server for Enerview. Packages the upstream
# dagster-mcp (https://github.com/fabdendev/dagster-mcp, MIT) from PyPI and
# serves it over streamable-http on :8000/mcp via serve.py.
FROM python:3.12-slim AS build
ENV PIP_DISABLE_PIP_VERSION_CHECK=1 \
    PIP_NO_CACHE_DIR=1
RUN python -m venv /app/.venv
COPY requirements.txt /tmp/requirements.txt
# Every dependency is pinned with hashes (regenerate with the command at the top
# of requirements.txt when bumping dagster-mcp in requirements.in).
RUN /app/.venv/bin/pip install --require-hashes -r /tmp/requirements.txt

FROM python:3.12-slim AS runtime
# Non-root runtime (uid 65532, matches the distroless "nonroot" convention).
RUN groupadd -g 65532 nonroot \
 && useradd -u 65532 -g 65532 -M -s /usr/sbin/nologin nonroot
COPY --from=build /app/.venv /app/.venv
COPY serve.py /app/serve.py
# Read-only by default: write tools (launch, terminate, schedules, sensors,
# backfills, reload) are not registered unless DAGSTER_READ_ONLY=false.
ENV PATH="/app/.venv/bin:${PATH}" \
    PYTHONUNBUFFERED=1 \
    PYTHONDONTWRITEBYTECODE=1 \
    HOME=/tmp \
    DAGSTER_READ_ONLY=true \
    MCP_HOST=0.0.0.0 \
    MCP_PORT=8000 \
    MCP_PATH=/mcp
USER 65532:65532
WORKDIR /app
EXPOSE 8000
ENTRYPOINT ["python", "/app/serve.py"]
