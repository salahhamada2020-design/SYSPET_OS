FROM debian:bookworm-slim
RUN apt-get update && apt-get install -y --no-install-recommends bash gawk coreutils jq && rm -rf /var/lib/apt/lists/*
WORKDIR /app
COPY predict.sh /app/predict.sh
RUN chmod 755 /app/predict.sh
ENTRYPOINT ["/bin/bash", "/app/predict.sh"]
