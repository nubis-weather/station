FROM --platform=$BUILDPLATFORM golang:1.27-alpine@sha256:116c17d8c68fa18fe4d06e6701246279c4640780f2b45d91282fa33b3bc8e3b1 AS builder

# podinfo source commit built as the service binary (podinfo 7.0.0).
ARG PODINFO_COMMIT=8f30e3ad3bf6e7b49dff35cf5e00bc0fa83233a0
# The service's own version, reported by /version and --version.
ARG APP_VERSION=1.0.0
# Commit SHA of this repository, passed by the build workflow.
ARG REVISION=unknown
ARG TARGETOS
ARG TARGETARCH

RUN apk add --no-cache git
WORKDIR /src
RUN git init -q . && \
    git fetch -q --depth 1 https://github.com/stefanprodan/podinfo.git "${PODINFO_COMMIT}" && \
    git checkout -q FETCH_HEAD
RUN CGO_ENABLED=0 GOOS=${TARGETOS} GOARCH=${TARGETARCH} go build -trimpath -ldflags "-s -w \
    -X github.com/stefanprodan/podinfo/pkg/version.VERSION=${APP_VERSION} \
    -X github.com/stefanprodan/podinfo/pkg/version.REVISION=${REVISION}" \
    -o /usr/local/bin/app ./cmd/podinfo

FROM alpine:3.25@sha256:69447917796609cfd4bc55d0e4989e311549510ca3c5ee4eb768e25dce5f78bc
RUN addgroup -S -g 10001 app && adduser -S -u 10001 -G app app && apk --no-cache add ca-certificates
COPY --from=builder /src/LICENSE /usr/share/licenses/podinfo/LICENSE
COPY --from=builder /usr/local/bin/app /usr/local/bin/app
USER 10001:10001
ENTRYPOINT ["/usr/local/bin/app"]
