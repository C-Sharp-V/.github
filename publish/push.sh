#!/bin/bash
# Pushes the packages to the NuGet source, except those it already has.
set -euo pipefail
source "$(dirname "$0")/common.sh"

for package in packages/*.nupkg; do
  retry dotnet nuget push "$package" --api-key "$NUGET_API_KEY" --source "$NUGET_SOURCE" --skip-duplicate
done
