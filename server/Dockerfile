FROM debian:13-slim
RUN apt-get update \
  && apt-get install -y --no-install-recommends ca-certificates curl libfontconfig1 \
  && rm -rf /var/lib/apt/lists/* \
  && useradd --create-home --uid 1000 game \
  && mkdir -p /data \
  && chown game /data
COPY --chmod=755 card-saga.x86_64 /app/card-saga
USER game
ENV XDG_DATA_HOME=/data XDG_CACHE_HOME=/tmp
EXPOSE 47780 47781
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s CMD curl -fs http://127.0.0.1:47781/health
CMD ["/app/card-saga", "--headless"]
