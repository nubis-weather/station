# Nubis Weather service

This repository holds one Nubis Weather service. The service binary is
[podinfo](https://github.com/stefanprodan/podinfo), built from source at a
pinned commit: the repository has a Dockerfile and workflows, no source code.
The service's name and description come from this repository.

The image holds only the binary, `/usr/local/bin/app`, as its entrypoint, and
runs as the unprivileged user `app` (UID 10001). It serves HTTP on port 9898, with
`/healthz` and `/readyz` for the probes and `/version` for the running
version.

This repository was generated from
[nubis-weather/service-template](https://github.com/nubis-weather/service-template).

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
the value on `/version` and `--version`; the image tags stay `main` and
`main-<commit SHA>`.

## Change the podinfo commit

Set `PODINFO_COMMIT` in the `Dockerfile` to the full SHA of a commit in
`github.com/stefanprodan/podinfo`, update the comment above it with the
podinfo version, and open a pull request. The build fails if the commit does
not exist or does not build.

## Verify the signature

Set `repo` to the name of this repository (`station` in this example):

```sh
repo=station
cosign verify \
  --certificate-oidc-issuer https://token.actions.githubusercontent.com \
  --certificate-identity-regexp "^https://github\.com/nubis-weather/${repo}/\.github/workflows/publish\.yaml@refs/heads/main$" \
  "ghcr.io/nubis-weather/${repo}:main"
```

## Dependencies

Dependabot opens one pull request on the 1st and the 15th of each month with
the updates of the GitHub Actions and of the Dockerfile base images.

The service binary is built from
[podinfo](https://github.com/stefanprodan/podinfo), licensed under Apache-2.0.
