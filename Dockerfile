# syntax=docker/dockerfile:1@sha256:572cebbc2b15e6f84c077742952674889cb63cd5e9b80abdffcbe587b6f19183

# ---- build stage ----
FROM golang:1.27.5-bookworm@sha256:d4287285014a0f2664e06158c254c19ac707abbdc2120e66cf6a5b6b6d29ed8f AS builder

RUN apt-get update && apt-get install -y --no-install-recommends \
    libvips-dev \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /src
COPY go.mod go.sum ./
RUN go mod download

COPY . .
ARG VERSION=dev
RUN CGO_ENABLED=1 GOOS=linux go build \
    -ldflags "-X main.version=${VERSION}" \
    -o /out/media-delivery ./cmd/media-delivery

# ---- runtime stage ----
FROM debian:bookworm-slim@sha256:8fc23199a66929a35c183c2592c022cd5a99f07fd512fc0e1b9cee4b7329fe2c

RUN apt-get update && apt-get install -y --no-install-recommends \
    libvips42 \
    ca-certificates \
    curl \
    && rm -rf /var/lib/apt/lists/*

COPY --from=builder /out/media-delivery /usr/local/bin/media-delivery

# Default cache dir (override via CACHE_DIR env or k8s emptyDir mount)
RUN mkdir -p /cache

ENV HOST=0.0.0.0 \
    PORT=3000 \
    ADMIN_PORT=3001 \
    CACHE_DIR=/cache \
    LOG_LEVEL=INFO \
    GOGC=200

EXPOSE 3000
EXPOSE 3001

ENTRYPOINT ["media-delivery"]
CMD ["serve"]
