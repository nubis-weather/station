# Nubis Weather service

This repository holds one Nubis Weather service. The service binary is
[podinfo](https://github.com/stefanprodan/podinfo), imported as a Go module:
`main.go` runs the podinfo server with the service's own defaults, and
`go.mod` pins the podinfo release.

The image is Alpine with the binary `/usr/local/bin/app` as its entrypoint, and
runs as the unprivileged user `app` (UID 10001). It serves HTTP on port 9898, with
`/healthz` and `/readyz` for the probes and `/version` for the running
version.

This repository was generated from
[nubis-weather/service-template](https://github.com/nubis-weather/service-template).

## Publish

Every merge to `main` that changes more than Markdown files and files under
`.github/` builds the image for `linux/amd64` and `linux/arm64` and publishes it
to GHCR with two tags:

- `ghcr.io/nubis-weather/<repo>:main`, which moves with every such merge;
- `ghcr.io/nubis-weather/<repo>:main-<commit SHA>`, the full SHA of the merged
  commit.

The publish workflow then signs the image digest with cosign, keyless, using
the workflow's GitHub OIDC identity. The image carries the commit SHA as its
`org.opencontainers.image.revision` label, so every merge gives a new digest.

Pull requests build the image for both platforms without pushing it and lint
the workflows.

## Release a new service version

Bump `APP_VERSION` in the `Dockerfile` in a pull request. The service reports
the value on `/version` and `--version`. Once it is merged, run the `Release`
workflow on `main` with the same version:

```sh
gh workflow run release.yaml -R nubis-weather/<repo> --ref main -f version=1.2.3
```

The workflow checks that the version matches `APP_VERSION` on `main`, builds
the image for both platforms, publishes it as
`ghcr.io/nubis-weather/<repo>:1.2.3`, signs it, keyless, as `release.yaml` on
`main`, and creates the tag `v1.2.3` and its GitHub release on the released
commit. A released version is never replaced: the workflow fails if
the version exists in the registry with its signature, so a signed `1.2.3`
always names the same image. If a run fails, re-run its failed jobs: a
version that was pushed but not signed is built again. A
`v*` tag cannot be moved or deleted. Never push one: the workflow creates
it, and a tag pushed before the run makes the release name that tag's
commit instead of the published one.

The Nubis Weather clusters run each kind of build in one environment: dev runs
`main`, staging runs the latest release, and production runs the release pinned
for it in [k8s-apps](https://github.com/nubis-weather/k8s-apps).

## Update podinfo

Require the new podinfo release and open a pull request:

```sh
go get github.com/stefanprodan/podinfo/v7@v7.2.0 && go mod tidy
```

The service's defaults are set in `main.go` with `app.WithDefault`, by flag
name. A default for a flag that podinfo no longer has makes the binary exit
with code 1 at start.

## Verify the signature

Set `repo` to the name of this repository (`station` in this example), then
verify `main` and a release:

```sh
repo=station
cosign verify \
  --certificate-oidc-issuer https://token.actions.githubusercontent.com \
  --certificate-identity-regexp "^https://github\.com/nubis-weather/${repo}/\.github/workflows/publish\.yaml@refs/heads/main$" \
  "ghcr.io/nubis-weather/${repo}:main"
cosign verify \
  --certificate-oidc-issuer https://token.actions.githubusercontent.com \
  --certificate-identity-regexp "^https://github\.com/nubis-weather/${repo}/\.github/workflows/release\.yaml@refs/heads/main$" \
  "ghcr.io/nubis-weather/${repo}:1.2.3"
```

## Dependencies

Dependabot opens one pull request on the 1st and the 15th of each month with
the updates of the GitHub Actions and of the Dockerfile base images. The
podinfo module is updated by hand.
