#!/usr/bin/env bash

# Prints the PHP_VERSION build argument for a minor version of PHP: the version itself once Docker Hub
# publishes php:X.Y-cli, "X.Y-rc" while only its pre-releases are published there, from the first alpha
# to the last release candidate. Before the first alpha, Docker Hub has neither, and the build cannot start.

set -euo pipefail

version="${1:?usage: $0 <major.minor>}"

for candidate in "${version}" "${version}-rc"; do
    if docker buildx imagetools inspect "php:${candidate}-cli" > /dev/null 2>&1; then
        echo "${candidate}"
        exit 0
    fi
done

echo "Docker Hub has neither php:${version}-cli nor php:${version}-rc-cli: PHP ${version} has no alpha yet." >&2
exit 1
