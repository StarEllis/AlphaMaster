ARG PYTHON_IMAGE=m.daocloud.io/docker.io/library/python:3.11-slim

FROM ${PYTHON_IMAGE} AS builder

ARG PIP_INDEX_URL=https://mirrors.aliyun.com/pypi/simple/
ARG TORCH_WHEEL_URL=https://mirrors.aliyun.com/pytorch-wheels/cpu/torch-2.9.1%2Bcpu-cp311-cp311-manylinux_2_28_x86_64.whl

ENV PIP_DISABLE_PIP_VERSION_CHECK=1 \
    PIP_NO_CACHE_DIR=1 \
    PIP_INDEX_URL=${PIP_INDEX_URL} \
    VIRTUAL_ENV=/opt/venv

RUN python -m venv "$VIRTUAL_ENV"

ENV PATH="$VIRTUAL_ENV/bin:$PATH"
WORKDIR /build
COPY requirements-docker.txt ./
RUN pip install --upgrade pip \
    && pip install "$TORCH_WHEEL_URL" \
    && pip install -r requirements-docker.txt

FROM ${PYTHON_IMAGE} AS runtime

ARG DEBIAN_MIRROR=mirrors.aliyun.com

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PATH="/opt/venv/bin:$PATH" \
    KLINE_CACHE_DIR=/app/data

RUN sed -i "s|deb.debian.org|${DEBIAN_MIRROR}|g; s|security.debian.org|${DEBIAN_MIRROR}|g" /etc/apt/sources.list.d/debian.sources \
    && apt-get update \
    && apt-get install -y --no-install-recommends libgomp1 \
    && rm -rf /var/lib/apt/lists/* \
    && groupadd --gid 10001 alphamaster \
    && useradd --uid 10001 --gid alphamaster --home-dir /app --shell /usr/sbin/nologin alphamaster

COPY --from=builder /opt/venv /opt/venv

WORKDIR /app
COPY --chown=alphamaster:alphamaster . .
RUN mkdir -p data checkpoints strategies logs runtime \
    && sed -i 's/\r$//' docker-entrypoint.sh \
    && chmod +x docker-entrypoint.sh \
    && chown -R alphamaster:alphamaster /app

USER alphamaster
EXPOSE 8765

HEALTHCHECK --interval=30s --timeout=5s --start-period=30s --retries=3 \
    CMD python -c "import urllib.request; urllib.request.urlopen('http://127.0.0.1:8765/', timeout=3)" || exit 1

ENTRYPOINT ["./docker-entrypoint.sh"]
CMD ["python", "run_web.py", "--host", "0.0.0.0", "--port", "8765"]
