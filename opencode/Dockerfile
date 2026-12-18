# Pinned to the upstream OpenCode release. Bump this and config.yaml's
# "version" when you want a newer server.
ARG OPENCODE_VERSION=2.6.3

FROM ghcr.io/anomalyco/opencode:${OPENCODE_VERSION}

# Only jq is added: it reads the add-on option from /data/options.json.
# Nothing from Home Assistant is requested or mounted.
RUN apk add --no-cache jq

COPY run.sh /run.sh
RUN chmod 0755 /run.sh

EXPOSE 4096

ENTRYPOINT ["/run.sh"]
