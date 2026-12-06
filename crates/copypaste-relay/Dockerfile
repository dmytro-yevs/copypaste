# syntax=docker/dockerfile:1
#
# Build from source, from the repository root:
#   docker build -f crates/copypaste-relay/Dockerfile -t copypaste-relay .
#
# Release images copy the published release binaries instead of compiling, so
# the image runs the same bytes as the release assets:
#   docker buildx build -f crates/copypaste-relay/Dockerfile --target release \
#     --build-context dist=<dir with linux-amd64/ and linux-arm64/> \
#     --platform linux/amd64,linux/arm64 .
#
# The binary is static (musl), so the runtime image needs no C library.

FROM rust:1.96-alpine@sha256:a41f7740f8b45d45795624eec13a8b42263cc700f19f7e4e86e04d3dda08a479 AS build
RUN apk add --no-cache musl-dev
WORKDIR /src
COPY . .
# The image's own toolchain builds; the repository pin would download another.
RUN rm -f rust-toolchain.toml \
    && cargo build --release --locked -p copypaste-relay \
    && install -D -m 0755 target/release/copypaste-relay /out/copypaste-relay

FROM gcr.io/distroless/static-debian13:nonroot@sha256:8ce6dd87e9823c5b48dcfb2c8604714ccb351ce59607327bcc4957448da279b5 AS runtime
LABEL org.opencontainers.image.title="CopyPaste relay" \
      org.opencontainers.image.description="Self-hosted relay for CopyPaste sync across networks. Forwards end-to-end encrypted traffic and stores nothing." \
      org.opencontainers.image.source="https://github.com/dmytro-yevs/copypaste" \
      org.opencontainers.image.documentation="https://github.com/dmytro-yevs/copypaste/tree/main/packaging/relay" \
      org.opencontainers.image.licenses="MIT OR Apache-2.0"
USER nonroot:nonroot
EXPOSE 8080 3478/udp
HEALTHCHECK --interval=30s --timeout=5s --start-period=5s --retries=3 \
    CMD ["/usr/local/bin/copypaste-relay", "--health-check"]
ENTRYPOINT ["/usr/local/bin/copypaste-relay"]

FROM runtime AS release
ARG TARGETARCH
COPY --from=dist linux-${TARGETARCH}/copypaste-relay /usr/local/bin/copypaste-relay

FROM runtime AS source
COPY --from=build /out/copypaste-relay /usr/local/bin/copypaste-relay
