# Nubis Weather service

This repository holds the Nubis Weather station service. The service binary is
[podinfo](https://github.com/stefanprodan/podinfo), imported as a Go module:
`main.go` runs the podinfo server with the service's own defaults, and
`go.mod` pins the podinfo release.

The image is Alpine with the binary `/usr/local/bin/app` as its entrypoint, and
runs as the unprivileged user `app` (UID 10001). It serves HTTP on port 9898, with
`/healthz` and `/readyz` for the probes and `/version` for the running
version.

This repository was generated from
[nubis-weather/service-template](https://github.com/nubis-weather/service-template).
The `uiMessage` in `main.go` is set to the repository description.

## Publish

Every merge to `main` builds the image for `linux/amd64` and `linux/arm64`
and publishes it to GHCR with two tags:

- `ghcr.io/nubis-weather/<repo>:main`, which moves with every merge;
- `ghcr.io/nubis-weather/<repo>:main-<commit SHA>`, the full SHA of the merged
  commit.

The publish workflow then signs the image digest with cosign, keyless, using
the workflow's GitHub OIDC identity. The image carries the commit SHA as its
`org.opencontainers.image.revision` label, so every merge gives a new digest.

Pull requests build the image for both platforms without pushing it and lint
the workflows.

## Release a new service version

Bump `APP_VERSION` in the `Dockerfile` in a pull request. The service reports
the value on `/version` and `--version`. Once it is merged, tag the merge
commit with the same version:

```sh
git tag -s -m v1.2.3 v1.2.3 <merge commit> && git push origin v1.2.3
```

Only org admins can create `v*` tags. The release workflow checks that the
tagged commit is on `main` and that the tag matches `APP_VERSION`, builds the
image for both platforms, publishes it as
`ghcr.io/nubis-weather/<repo>:1.2.3` and signs it, keyless, as
`release.yaml` on the tag. A version is published once: the workflow fails if
the version already exists in the registry, so `1.2.3` always names the same
image.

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
  --certificate-identity-regexp "^https://github\.com/nubis-weather/${repo}/\.github/workflows/release\.yaml@refs/tags/v[0-9]+\.[0-9]+\.[0-9]+$" \
  "ghcr.io/nubis-weather/${repo}:1.2.3"
```

## Dependencies

Dependabot opens one pull request on the 1st and the 15th of each month with
the updates of the GitHub Actions and of the Dockerfile base images. The
podinfo module is updated by hand.

The service binary is built from
[podinfo](https://github.com/stefanprodan/podinfo), licensed under Apache-2.0.
