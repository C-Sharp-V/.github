#!/bin/bash
# Publishes the packages to the GitHub release. The release is a draft until it has all its packages.
set -euo pipefail
source "$(dirname "$0")/common.sh"

tagged=$(retry gh api "repos/$GH_REPO/git/matching-refs/tags/$TAG" --jq ".[] | select(.ref == \"refs/tags/$TAG\") | .ref")
if [ -n "$tagged" ]; then
  commit=$(retry gh api "repos/$GH_REPO/commits/$TAG" --jq .sha)
  [ "$commit" = "$GITHUB_SHA" ] || fail "$TAG was already released from commit $commit. Change the version, or run the failed job of that commit again."
fi

release=$(retry gh release list --limit 1000 --json tagName,isDraft --jq ".[] | select(.tagName == \"$TAG\") | if .isDraft then \"draft\" else \"published\" end")
if [ -z "$release" ]; then
  gh release create "$TAG" --draft --target "$GITHUB_SHA" --title "$TAG" --notes 'Automatic deployment'
  release=draft
fi

if [ "$release" = draft ]; then
  retry gh release upload "$TAG" packages/*.nupkg --clobber
  retry gh release edit "$TAG" --target "$GITHUB_SHA" --draft=false
else
  retry gh release view "$TAG" --json assets --jq '.assets[].name' > assets.txt
  for package in packages/*.nupkg; do
    grep -qxF "$(basename "$package")" assets.txt || retry gh release upload "$TAG" "$package"
  done
fi
