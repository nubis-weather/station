FROM --platform=$BUILDPLATFORM golang:1.27-alpine@sha256:8a75a689dd0c842764e6df05ff6d8a06fd2c2824f3668352f747bef28e6b39fa AS builder

WORKDIR /src
COPY go.mod go.sum ./
RUN go mod download
COPY main.go ./

# The service's own version, reported by /version and --version.
ARG APP_VERSION=1.1.0
# Commit SHA of this repository, passed by the build workflow.
ARG REVISION=unknown
ARG TARGETOS
ARG TARGETARCH

RUN CGO_ENABLED=0 GOOS=${TARGETOS} GOARCH=${TARGETARCH} go build -trimpath -ldflags "-s -w \
    -X github.com/stefanprodan/podinfo/v7/pkg/version.VERSION=${APP_VERSION} \
    -X github.com/stefanprodan/podinfo/v7/pkg/version.REVISION=${REVISION}" \
    -o /usr/local/bin/app .

FROM alpine:3.25@sha256:deacde40308b959536d03736c06b3d40e090189155a25fe244ec5c606cf9dc2e
RUN apk upgrade --no-cache \
 && addgroup -S -g 10001 app && adduser -S -u 10001 -G app app \
 && apk --no-cache add ca-certificates
COPY LICENSE /usr/share/licenses/podinfo/LICENSE
COPY --from=builder /usr/local/bin/app /usr/local/bin/app
USER 10001:10001
ENTRYPOINT ["/usr/local/bin/app"]
