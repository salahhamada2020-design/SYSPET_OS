FROM debian:bookworm-slim
RUN apt-get update && apt-get install -y --no-install-recommends bash coreutils gawk jq procps && rm -rf /var/lib/apt/lists/*
WORKDIR /app
COPY guard.sh /app/guard.sh
RUN chmod 755 /app/guard.sh
ENTRYPOINT ["/bin/bash", "/app/guard.sh"]
