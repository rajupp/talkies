#!/bin/bash
# Builds the release APK, signed with the project's key, and attaches it to the GitHub release of the version in
# app/build.gradle as talkies.apk: what people install with adb, and what Talkies settings → Updates installs.
# Builds a clean copy of the committed code, so changes you haven't committed never end up in a release.
# Only the maintainer can run it: it needs release.properties (never in git) and the key it points to.
#   ./release-apk.sh --check    builds the last commit to build/talkies.apk, to try on a TV; uploads nothing
#   ./release-apk.sh            builds the release's tag and uploads it; the release must already exist
#                               (gh release create vX.Y.Z …)
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
cd "$HERE"
export JAVA_HOME="${JAVA_HOME:-/opt/homebrew/opt/openjdk@17/libexec/openjdk.jdk/Contents/Home}"
export ANDROID_HOME="${ANDROID_HOME:-/opt/homebrew/share/android-commandlinetools}"
CHECK=
case "${1:-}" in
    --check) CHECK=1 ;;
    "") ;;
    *) echo "Usage: ./release-apk.sh [--check]"; exit 1 ;;
esac
[ -f release.properties ] || { echo "No release.properties: only the project's key can sign releases."; exit 1; }
VERSION="$(git show HEAD:app/build.gradle | sed -n "s/.*versionName '\(.*\)'.*/\1/p")"
if [ -n "$CHECK" ]; then
    COMMIT="$(git rev-parse HEAD)"
else
    # The tag on GitHub, not a local one: the APK has to be the code the release shows.
    git fetch -q origin "refs/tags/v$VERSION" || { echo "!! No v$VERSION on GitHub: create the release first."; exit 1; }
    COMMIT="$(git rev-parse 'FETCH_HEAD^{commit}')"
fi
if [ -n "$(git status --porcelain)" ]; then
    echo "== Left out, not committed:"
    git status --short
fi
SRC="$(mktemp -d "${TMPDIR:-/tmp}/talkies-release.XXXXXX")"
trap 'rm -rf "$SRC"' EXIT
git archive "$COMMIT" | tar xf - -C "$SRC"
BUILT="$(sed -n "s/.*versionName '\(.*\)'.*/\1/p" "$SRC/app/build.gradle")"
[ "$BUILT" = "$VERSION" ] || { echo "!! v$VERSION on GitHub has version $BUILT in app/build.gradle."; exit 1; }
ln -s "$HERE/release.properties" "$SRC/release.properties"
# The key Talkies checks updates against (SelfUpdate.RELEASE_CERT).
CERT="$(sed -n 's/.*RELEASE_CERT = "\([0-9a-f]*\)".*/\1/p' "$SRC/app/src/main/java/com/techpp/glass/SelfUpdate.java")"
echo "== Building $VERSION from $(git log -1 --format='%h %s' "$COMMIT")"
(cd "$SRC" && ./gradlew -q assembleRelease)
APK="$SRC/app/build/outputs/apk/release/app-release.apk"
SIGNER="$(ls -d "$ANDROID_HOME"/build-tools/*/ | tail -1)apksigner"
GOT="$("$SIGNER" verify --print-certs "$APK" | sed -n 's/.*certificate SHA-256 digest: //p' | head -1)"
[ -n "$CERT" ] && [ "$GOT" = "$CERT" ] || { echo "!! The APK isn't signed with the release key (got $GOT)."; exit 1; }
mkdir -p build
cp "$APK" build/talkies.apk
echo "== build/talkies.apk: $(wc -c < build/talkies.apk | tr -d ' ') bytes, SHA-256 $(shasum -a 256 build/talkies.apk | cut -d' ' -f1)"
if [ -n "$CHECK" ]; then echo "Checked only: nothing uploaded."; exit 0; fi
echo "== Attaching talkies.apk to v$VERSION"
gh release upload "v$VERSION" build/talkies.apk --clobber
echo "Done: https://github.com/rajupp/talkies/releases/tag/v$VERSION"
