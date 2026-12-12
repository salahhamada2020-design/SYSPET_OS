FROM debian:bookworm-slim
RUN apt-get update && apt-get install -y --no-install-recommends bash coreutils gawk procps util-linux jq findutils && rm -rf /var/lib/apt/lists/*
WORKDIR /app
COPY collect.sh /app/collect.sh
RUN chmod 755 /app/collect.sh
ENTRYPOINT ["/bin/bash", "/app/collect.sh"]
