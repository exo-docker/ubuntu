# exoplatform/ubuntu Docker image <!-- omit in toc -->

[![Build & publish eXo Ubuntu images](https://github.com/exo-docker/ubuntu/actions/workflows/build.yml/badge.svg)](https://github.com/exo-docker/ubuntu/actions/workflows/build.yml)

## Supported tags and respective `Dockerfile` links

| Ubuntu edition                         | Docker tags             | Dockerfile                                   | Platforms                      |
| -------------------------------------- | ----------------------- | -------------------------------------------- | ------------------------------ |
| Ubuntu Rolling (latest normal release) | `rolling`               | [(rolling/Dockerfile)](./rolling/Dockerfile) | `linux/amd64`, `linux/arm64`   |
| Ubuntu 26.04 (latest LTS)              | `26.04`, `26`, `latest` | [(26.04/Dockerfile)](./26.04/Dockerfile)     | `linux/amd64`, `linux/arm64`   |
| Ubuntu 24.04                           | `24.04`, `24`           | [(24.04/Dockerfile)](./24.04/Dockerfile)     | `linux/amd64`                  |
| Ubuntu Jammy Jellyfish (22.04 LTS)     | `22.04`, `22`           | [(22.04/Dockerfile)](./22.04/Dockerfile)     | `linux/amd64`                  |
| Ubuntu Focal Fossa (20.04 LTS, EOL)    | `20.04`, `20`           | [(20.04/Dockerfile)](./20.04/Dockerfile)     | `linux/amd64`                  |

> **Note:** 
> - `latest` points to the most recent LTS (26.04). `rolling` tracks the newest Ubuntu release (non-LTS or LTS).
> - Multi-platform support (`amd64` and `arm64`) is available for Ubuntu 26.04 and Rolling editions.

## Image content

* **[Tini](https://github.com/krallin/tini) v0.19.0** – minimal init for containers

```dockerfile
# Default entrypoint
ENTRYPOINT ["/usr/local/bin/tini", "--"]
# Default CMD
CMD ["/your/program", "-and", "-its", "arguments"]
```

* **[Gosu](https://github.com/tianon/gosu)** – sudo/su replacement for containers

| Images                     | Gosu build                                                                                           | Verification    |
| -------------------------- | ---------------------------------------------------------------------------------------------------- | --------------- |
| `24.04`, `26.04`, `rolling` | [questdb/gosu](https://github.com/questdb/gosu) fork, rebuilt with recent Go releases to fix CVEs | Pinned SHA-256  |
| `22.04`                    | [tianon/gosu](https://github.com/tianon/gosu) v1.19                                                  | GPG signature   |
| `20.04`                    | [tianon/gosu](https://github.com/tianon/gosu) v1.12                                                  | GPG signature   |

```bash
# Usage examples
gosu tianon bash
gosu nobody:root bash -c 'whoami && id'
gosu 1000:1 id
```

* Tooling included: `gpg`, `curl`, `wget`, `unzip`, `htop`
* `wait-for-it.sh` script to wait for TCP host/port availability ([more info](https://github.com/vishnubob/wait-for-it))

```bash
#!/usr/bin/env bash
# wait for a MySQL database (max 60 seconds)
wait-for-it.sh my-db:3306 -s -t 60 || { echo "ERROR mysql database unavailable after 60s! Abort."; exit 1; }
```

* Ubuntu package repositories:

```txt
deb http://archive.ubuntu.com/ubuntu $(lsb_release -cs) main restricted universe multiverse
deb http://archive.ubuntu.com/ubuntu $(lsb_release -cs)-updates main restricted universe multiverse
deb http://archive.ubuntu.com/ubuntu $(lsb_release -cs)-backports main restricted universe multiverse
deb http://archive.ubuntu.com/ubuntu $(lsb_release -cs)-security main restricted universe multiverse
```

## Run

```bash
# Start a container with an interactive shell
docker run --rm -ti exoplatform/ubuntu bash

# Start a container and run htop
docker run --rm -ti exoplatform/ubuntu htop
```

## Build

```bash
# Get the sources
git clone https://github.com/exo-docker/ubuntu.git
cd ubuntu

# Build an image, from the repository root
docker build -t exoplatform/ubuntu -f 24.04/Dockerfile .
```

## Repository layout

* `<version>/Dockerfile`: one image per Ubuntu version
* `common/`: files copied into every image
* `.github/`: the build and gosu update workflows

## Gosu updates

The [Update gosu](./.github/workflows/update-gosu.yml) workflow runs every day, and on demand from the Actions tab. When [questdb/gosu](https://github.com/questdb/gosu/releases) has a newer release, it updates `GOSU_VERSION` and the pinned checksums, builds the updated `amd64` images and opens a pull request.

* Check the upstream release before merging: the fork publishes no signature.
* `arm64` images are not built by this workflow.
* Closing a pull request skips that version.
* `20.04` and `22.04` are updated by hand.

## Multi-platform builds

For Ubuntu 26.04 and Rolling editions, images are built for both `linux/amd64` and `linux/arm64` architectures.
```