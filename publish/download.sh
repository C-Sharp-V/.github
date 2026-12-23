#!/bin/bash
# Downloads the packages that AppVeyor built on master for the commit to the packages folder, and outputs the tag of the release.
set -euo pipefail
source "$(dirname "$0")/common.sh"

get() {
  curl -sSfL --retry 5 --retry-all-errors "$@"
}

[ "$GITHUB_REF" = refs/heads/master ] || fail "Packages are only published from master, not from $GITHUB_REF."

url=$(retry gh api "repos/$GH_REPO/commits/$GITHUB_SHA/status" --jq '[.statuses[] | select(.context == "continuous-integration/appveyor/branch")][0].target_url // ""')
[ -n "$url" ] || fail "AppVeyor has not built commit $GITHUB_SHA."
[[ "$url" =~ ^https://ci\.appveyor\.com/project/([0-9A-Za-z._-]+/[0-9A-Za-z._-]+)/builds/([0-9]+)$ ]] || fail "Unexpected AppVeyor link: $url"
echo "AppVeyor build: $url"
api=https://ci.appveyor.com/api
get "$api/projects/${BASH_REMATCH[1]}/builds/${BASH_REMATCH[2]}" > build.json

jq -e --arg repo "$GH_REPO" --arg sha "$GITHUB_SHA" \
  '.project.repositoryName == $repo and .build.commitId == $sha and .build.branch == "master" and (.build.pullRequestId | not)' build.json > /dev/null ||
  fail "The last AppVeyor build of commit $GITHUB_SHA is not a build of master."
status=$(jq -r .build.status build.json)
[ "$status" = success ] || fail "The AppVeyor build of $GITHUB_SHA did not succeed, or is not finished: its status is '$status'."

# A job may pack both variants: the Debug packages are taken from the Debug jobs only, and the others from the Release jobs only.
mkdir packages
for configuration in Release Debug; do
  for job in $(jq -r --arg name "Configuration: $configuration" '.build.jobs[] | select(.name | endswith($name)) | .jobId' build.json); do
    get "$api/buildjobs/$job/artifacts" > artifacts.json
    jq -r '.[].fileName | select(endswith(".nupkg"))' artifacts.json > names.txt
    while IFS= read -r name; do
      package=$(basename "$name")
      case "$package" in
        "$PACKAGE_ID-Debug".*) variant=Debug ;;
        "$PACKAGE_ID".*) variant=Release ;;
        *) fail "Unexpected package: $package" ;;
      esac
      [ "$variant" = "$configuration" ] || continue
      [ ! -f "packages/$package" ] || fail "Several $configuration jobs have the package $package."
      get "$api/buildjobs/$job/artifacts/$name" -o "packages/$package"
    done < names.txt
  done
done
ls -l packages

version=
for package in "packages/$PACKAGE_ID".[0-9]*.nupkg; do
  [ -f "$package" ] || fail "The package $PACKAGE_ID is missing. AppVeyor may have deleted it: build the commit again there."
  [ -z "$version" ] || fail "There are several versions of the package $PACKAGE_ID."
  version=${package#"packages/$PACKAGE_ID."}
  version=${version%.nupkg}
done
[[ "$version" =~ ^[0-9]+(\.[0-9]+){1,3}(-[0-9A-Za-z.-]+)?$ ]] || fail "Invalid version: '$version'"

# The packages of the two variants go in pairs, including those of each runtime (such as .win-x64).
for package in packages/*.nupkg; do
  name=$(basename "$package")
  [[ "$name" == *".$version.nupkg" ]] || fail "The package $name does not have version $version."
  case "$name" in
    "$PACKAGE_ID-Debug".*)
      [ "$HAS_DEBUG_PACKAGE" = true ] || fail "Unexpected Debug package: $name"
      other="$PACKAGE_ID${name#"$PACKAGE_ID-Debug"}"
      ;;
    *)
      [ "$HAS_DEBUG_PACKAGE" = true ] || continue
      other="$PACKAGE_ID-Debug${name#"$PACKAGE_ID"}"
      ;;
  esac
  [ -f "packages/$other" ] || fail "The package $other is missing."
done

echo "tag=v$version" >> "$GITHUB_OUTPUT"
