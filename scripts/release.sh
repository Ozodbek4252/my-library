#!/usr/bin/env bash
# Publishes a new build to GitHub Releases so the app can update itself.
#
# Usage: scripts/release.sh "What changed in this build"
#
# Build releases only on the same Mac every time. Android installs an update
# over the old app only when both are signed with the same key.
set -euo pipefail

notes="${1:-}"
if [ -z "$notes" ]; then
  echo "Usage: scripts/release.sh \"release notes\"" >&2
  exit 1
fi

cd "$(dirname "$0")/.."

if [ -n "$(git status --porcelain)" ]; then
  echo "The git tree is not clean. Commit or stash your changes first." >&2
  exit 1
fi

# pubspec.yaml has a line like: version: 1.0.0+1
current=$(grep -E '^version:' pubspec.yaml | head -1 | awk '{print $2}')
name="${current%%+*}"
build="${current##*+}"
next=$((build + 1))
tag="v${name}+${next}"

echo "Releasing ${tag} (was ${current})"

# If the build fails, put the old version back so the tree stays clean.
trap 'git checkout -- pubspec.yaml' ERR

# macOS sed needs an empty backup suffix; this form works on both systems.
sed -i.bak "s/^version: .*/version: ${name}+${next}/" pubspec.yaml
rm -f pubspec.yaml.bak

flutter build apk --release

git add pubspec.yaml
trap - ERR
git commit -m "chore: release ${tag}"
git tag "$tag"
git push origin HEAD "$tag"

gh release create "$tag" \
  build/app/outputs/flutter-apk/app-release.apk \
  --title "$tag" \
  --notes "$notes"

echo "Done. Phones will see ${tag} the next time the app checks for updates."
