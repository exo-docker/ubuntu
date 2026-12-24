#!/usr/bin/env bash
# Bumps GOSU_VERSION and the pinned SHA-256 values in the Dockerfiles that install
# the questdb/gosu fork, when a newer release exists.
#
# Usage: update-gosu.sh   (run from the repository root, needs an authenticated gh)
# Writes "version" and "contexts" to GITHUB_OUTPUT when files were changed.
set -euo pipefail

REPO="questdb/gosu"

# The latest release excludes drafts and pre-releases
latest=$(gh api "repos/${REPO}/releases/latest" --jq .tag_name)
# The tag ends up in a Dockerfile, a branch name and URLs: accept only the known format
if [[ ! "${latest}" =~ ^[0-9]+\.[0-9]+-go[0-9]+\.[0-9]+(\.[0-9]+)?$ ]]; then
  echo "::error::Unexpected ${REPO} tag format: ${latest}"
  exit 1
fi

mapfile -t dockerfiles < <(grep -l "github.com/${REPO}/releases" -- */Dockerfile)
if ((${#dockerfiles[@]} == 0)); then
  echo "::error::No Dockerfile installs gosu from ${REPO}"
  exit 1
fi

outdated=()
for file in "${dockerfiles[@]}"; do
  current=$(sed -n 's/^ENV GOSU_VERSION=//p' "${file}")
  if [[ -z "${current}" ]]; then
    echo "::error::No 'ENV GOSU_VERSION=' line in ${file}"
    exit 1
  fi
  # Never downgrade
  if [[ "${current}" != "${latest}" && "$(printf '%s\n%s\n' "${current}" "${latest}" | sort -V | tail -n1)" == "${latest}" ]]; then
    echo "${file}: ${current} -> ${latest}"
    outdated+=("${file}")
  fi
done

if ((${#outdated[@]} == 0)); then
  echo "gosu is up to date (latest: ${latest})"
  exit 0
fi

tmp=$(mktemp -d)
trap 'rm -rf "${tmp}"' EXIT

declare -A sha
for arch in amd64 arm64; do
  curl -fsSL --retry 3 --max-time 300 --max-filesize 20000000 -o "${tmp}/gosu-${arch}" \
    "https://github.com/${REPO}/releases/download/${latest}/gosu-${arch}"
  sha[${arch}]=$(sha256sum "${tmp}/gosu-${arch}" | cut -d' ' -f1)
  # The download must match the digest GitHub recorded when the asset was uploaded
  digest=$(gh api "repos/${REPO}/releases/tags/${latest}" \
    --jq ".assets[] | select(.name == \"gosu-${arch}\") | .digest")
  if [[ "${digest}" != "sha256:${sha[${arch}]}" ]]; then
    echo "::error::gosu-${arch} checksum mismatch: downloaded ${sha[${arch}]}, release says '${digest}'"
    exit 1
  fi
done

contexts=()
for file in "${outdated[@]}"; do
  sed -i \
    -e "s/^ENV GOSU_VERSION=.*/ENV GOSU_VERSION=${latest}/" \
    -e "s/^ENV GOSU_SHA256_AMD64=.*/ENV GOSU_SHA256_AMD64=${sha[amd64]}/" \
    -e "s/^ENV GOSU_SHA256_ARM64=.*/ENV GOSU_SHA256_ARM64=${sha[arm64]}/" \
    "${file}"
  # Fail rather than open a PR with a new version and a stale or missing checksum
  for line in "ENV GOSU_SHA256_AMD64=${sha[amd64]}" "ENV GOSU_SHA256_ARM64=${sha[arm64]}"; do
    if ! grep -qx "${line}" "${file}"; then
      echo "::error::Could not set '${line}' in ${file}"
      exit 1
    fi
  done
  contexts+=("$(dirname "${file}")")
done

if [[ -n "${GITHUB_OUTPUT:-}" ]]; then
  {
    echo "version=${latest}"
    echo "contexts=${contexts[*]}"
  } >> "${GITHUB_OUTPUT}"
fi
