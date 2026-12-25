FROM debian:bookworm-slim

RUN apt-get update \
    && apt-get install -y --no-install-recommends bash fortune-mod fortunes-min cowsay netcat-openbsd \
    && rm -rf /var/lib/apt/lists/*

ENV PATH="/usr/games:${PATH}" \
    SRVPORT=4499

WORKDIR /app
COPY --chown=10001:10001 wisecow.sh /app/wisecow.sh
RUN chmod 0555 /app/wisecow.sh && chown 10001:10001 /app

USER 10001:10001
EXPOSE 4499

CMD ["./wisecow.sh"]
