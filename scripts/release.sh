#!/usr/bin/env bash
# Publishes a new build to GitHub Releases so the app can update itself.
#
# Usage: scripts/release.sh "What changed in this build" [version-name]
#
# The build number always goes up by one. Give a version name, like 1.0.1, to
# change the name people see. Without it, the name stays the same.
#
# Build releases only on the same Mac every time. Android installs an update
# over the old app only when both are signed with the same key.
set -euo pipefail

notes="${1:-}"
new_name="${2:-}"
if [ -z "$notes" ]; then
  echo "Usage: scripts/release.sh \"release notes\"" >&2
  exit 1
fi

cd "$(dirname "$0")/.."

if [ "$(git branch --show-current)" != "master" ]; then
  echo "Release from the master branch only. Merge your work first." >&2
  exit 1
fi

if ! gh auth status >/dev/null 2>&1; then
  echo "Not logged in to GitHub. Run: gh auth login" >&2
  exit 1
fi

if [ -n "$(git status --porcelain)" ]; then
  echo "The git tree is not clean. Commit or stash your changes first." >&2
  exit 1
fi

# pubspec.yaml has a line like: version: 1.0.0+1
current=$(grep -E '^version:' pubspec.yaml | head -1 | awk '{print $2}')
name="${current%%+*}"
if [ -n "$new_name" ]; then
  name="$new_name"
fi
build="${current##*+}"
next=$((build + 1))
tag="v${name}+${next}"

echo "Releasing ${tag} (was ${current})"

# If the build fails, put the old version back so the tree stays clean.
trap 'git checkout -- pubspec.yaml' ERR INT

# macOS sed needs an empty backup suffix; this form works on both systems.
sed -i.bak "s/^version: .*/version: ${name}+${next}/" pubspec.yaml
rm -f pubspec.yaml.bak

flutter build apk --release

git add pubspec.yaml
trap - ERR
git commit -m "chore: release ${tag}"
git tag "$tag"
git push origin HEAD "$tag"

apk=build/app/outputs/flutter-apk/app-release.apk

# The app reads this file to learn about the newest build. It has the same
# shape as a GitHub release. "+" must be written as %2B inside the URL.
info=build/version.json
python3 - "$tag" "$notes" "$apk" "$info" <<'PY'
import json, os, sys
tag, notes, apk, out = sys.argv[1:]
url = "https://github.com/Ozodbek4252/my-library/releases/download/%s/%s" % (
    tag.replace("+", "%2B"), os.path.basename(apk))
data = {"tag_name": tag, "body": notes, "assets": [{
    "name": os.path.basename(apk),
    "browser_download_url": url,
    "size": os.path.getsize(apk)}]}
with open(out, "w", encoding="utf-8") as f:
    json.dump(data, f, ensure_ascii=False)
PY

if ! gh release create "$tag" "$apk" "$info" --title "$tag" --notes "$notes"; then
  echo "The tag ${tag} is pushed but the release was not created." >&2
  echo "Do not run this script again. Retry just this step:" >&2
  echo "  gh release create \"$tag\" $apk $info --title \"$tag\" --notes \"...\"" >&2
  exit 1
fi

echo "Done. Phones will see ${tag} the next time the app checks for updates."
