FROM python:3.13.9-slim-bookworm@sha256:b685a4fa58bb19d1814d78a1ec0f0208f351452724f78b20212c984d6e124a34 AS base
WORKDIR /app
ENV UV_PROJECT_ENVIRONMENT=/opt/venv UV_LINK_MODE=copy UV_PYTHON_DOWNLOADS=never

FROM base AS dependencies
COPY pyproject.toml ./
RUN uv_requirement="$(python -c 'import tomllib; print(tomllib.load(open("pyproject.toml", "rb"))["tool"]["uv"]["required-version"])')" \
    && pip install --no-cache-dir --no-deps --only-binary=:all: "uv${uv_requirement}"
COPY uv.lock ./
RUN uv sync --locked --no-dev

FROM base AS runtime
COPY --from=dependencies /usr/local/bin/uv /usr/local/bin/uvx /usr/local/bin/
COPY --from=dependencies /opt/venv /opt/venv
COPY pyproject.toml uv.lock main.py ./
EXPOSE 8000
CMD ["/opt/venv/bin/uvicorn", "main:app", "--host", "0.0.0.0", "--port", "8000", "--reload"]
