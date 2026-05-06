# Sandbox image for testing third-party Skills.
# Read-only filesystem + no network is enforced at `docker run` time.
FROM python:3.12-slim

ENV DEBIAN_FRONTEND=noninteractive \
    PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1

RUN apt-get update && apt-get install -y --no-install-recommends \
        git \
        ripgrep \
        ca-certificates \
        curl \
        bash \
    && rm -rf /var/lib/apt/lists/*

# Common runtimes most Skills expect
RUN pip install --no-cache-dir \
        requests \
        pyyaml \
        markdown \
    || true

# Run as unprivileged user
RUN useradd -m -u 1000 sandbox
USER sandbox

WORKDIR /workspace

CMD ["bash"]
