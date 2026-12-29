FROM ghcr.io/open-webui/open-terminal:0.19.4

ARG OPENCODE_VERSION=2.7.0

USER root
RUN npm install --global --prefix /usr/local --include=optional \
        @opencode/cli@${OPENCODE_VERSION} \
    && npm cache clean --force

# Updates are delivered by rebuilding the image
ENV OPENCODE_DISABLE_AUTOUPDATE=1

USER user
RUN opencode --version