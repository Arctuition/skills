#!/bin/bash
# Bring the main arcsite_x checkout to a superproject ref, ready for an Android build.
# Usage: sync.sh [-n] [superproject-ref=origin/develop] [flutter-ref]
#   -n           dry run: check everything and print what would happen, change nothing.
#   flutter-ref  arcsite_flutter branch (on origin) or commit to test, e.g. a PR branch.
#                Default: the commit the superproject pins. Always checked out detached,
#                so no local branch is moved.
# Keeps the emulator patches (EGL fallbacks in app_framework and skia_canvas) across the switch.
# Build byproducts in arcsite_flutter (generated_bindings.dart, pubspec.lock files) are saved
# to $STATE_DIR/backups/ and reset. Any other local change stops the script before anything moves.
set -euo pipefail
. "$(dirname "$0")/common.sh"

DRY=0
if [ "${1:-}" = "-n" ]; then DRY=1; shift; fi
REF="${1:-origin/develop}"
FLUTTER_REF="${2:-}"
M="$ARCX_MAIN"
AF="$M/app_framework"
FL="$M/arcsite_flutter"
SK="$FL/plugins/skia_canvas"
AF_PATCH="$SCRIPT_DIR/egl_no_msaa_fallback.patch"
SK_PATCH="$SCRIPT_DIR/skia_canvas_no_msaa_fallback.patch"
BYPRODUCTS=(lib/generated_bindings.dart pubspec.lock scripts/pubspec.lock)

run() { if [ "$DRY" = 1 ]; then echo "  would run: $*"; else "$@"; fi; }
patch_files() { grep -E '^diff --git a/' "$1" | awk '{print substr($3, 3)}'; }
# Fail when <repo> has tracked changes other than the listed paths.
require_clean() {
    local repo="$1"; shift
    local out
    out=$(git -C "$repo" status --porcelain --untracked-files=no --ignore-submodules=all | awk '{print $2}' | grep -vxF -f <(printf '%s\n' "$@" "") || true)
    if [ -n "$out" ]; then
        echo "STOP: $repo has local changes the script will not touch:"
        echo "$out" | sed 's/^/  /'
        echo "Commit, stash or discard them (ask the user first), then rerun."
        exit 1
    fi
}
unpatch() { if git -C "$1" apply -R --check "$2" 2>/dev/null; then run git -C "$1" apply -R "$2"; fi; }
repatch() {
    if git -C "$1" apply --check "$2" 2>/dev/null; then
        git -C "$1" apply "$2" && echo "applied $(basename "$2")"
    elif ! git -C "$1" apply -R --check "$2" 2>/dev/null; then
        echo "WARNING: $(basename "$2") does not apply in $1 (maybe fixed upstream)"
    fi
}
state() { echo "superproject $(git -C "$M" rev-parse --short HEAD) [$(git -C "$M" branch --show-current)], app_framework $(git -C "$AF" rev-parse --short HEAD), arcsite_flutter $(git -C "$FL" rev-parse --short HEAD) [$(git -C "$FL" branch --show-current)]"; }

PREV_M=$(git -C "$M" rev-parse HEAD); PREV_M_BRANCH=$(git -C "$M" branch --show-current)
PREV_AF=$(git -C "$AF" rev-parse HEAD); PREV_FL=$(git -C "$FL" rev-parse HEAD)
echo "before: $(state)"

git -C "$M" fetch origin --quiet
git -C "$AF" fetch origin --quiet
git -C "$FL" fetch origin --quiet
REF_SHA=$(git -C "$M" rev-parse "$REF^{commit}")
APPFW_SHA=$(git -C "$M" ls-tree "$REF_SHA" app_framework | awk '{print $3}')
FLUTTER_SHA=$(git -C "$M" ls-tree "$REF_SHA" arcsite_flutter | awk '{print $3}')
if [ -z "$FLUTTER_REF" ]; then
    FLUTTER_TARGET="$FLUTTER_SHA"
elif git -C "$FL" rev-parse --verify --quiet "origin/$FLUTTER_REF^{commit}" >/dev/null; then
    FLUTTER_TARGET=$(git -C "$FL" rev-parse "origin/$FLUTTER_REF^{commit}")
else
    FLUTTER_TARGET=$(git -C "$FL" rev-parse "$FLUTTER_REF^{commit}")
fi
echo "target: superproject $REF ($REF_SHA), app_framework $APPFW_SHA, arcsite_flutter ${FLUTTER_REF:-pinned} ($FLUTTER_TARGET)"
if ! git -C "$FL" merge-base --is-ancestor "$FLUTTER_SHA" "$FLUTTER_TARGET"; then
    echo "WARNING: arcsite_flutter target is not based on the pinned $FLUTTER_SHA; FFI bindings may not match app_framework $APPFW_SHA"
fi

# Check every repo before moving any of them.
require_clean "$M"
# shellcheck disable=SC2046  # patch paths have no spaces
require_clean "$AF" $(patch_files "$AF_PATCH")
require_clean "$FL" "${BYPRODUCTS[@]}"
# shellcheck disable=SC2046
require_clean "$SK" $(patch_files "$SK_PATCH")

# superproject (submodules are moved below, one by one)
if [ "$REF" = origin/develop ] && [ "$(git -C "$M" branch --show-current)" = develop ]; then
    run git -C "$M" -c submodule.recurse=false merge --ff-only --quiet origin/develop
else
    run git -C "$M" -c submodule.recurse=false checkout --quiet --detach "$REF_SHA"
fi

# app_framework
unpatch "$AF" "$AF_PATCH"
run git -C "$AF" -c advice.detachedHead=false checkout --quiet --detach "$APPFW_SHA"
run git -C "$AF" submodule update --init --quiet
[ "$DRY" = 1 ] || repatch "$AF" "$AF_PATCH"

# arcsite_flutter
CHANGED=$(cd "$FL" && git diff --name-only -- "${BYPRODUCTS[@]}")
if [ -n "$CHANGED" ]; then
    BACKUP="$STATE_DIR/backups/arcsite_flutter-byproducts-$(date +%Y%m%d-%H%M%S).patch"
    if [ "$DRY" = 1 ]; then
        echo "  would save and reset build byproducts: $(echo $CHANGED)"
    else
        mkdir -p "$STATE_DIR/backups"
        (cd "$FL" && git diff -- "${BYPRODUCTS[@]}") > "$BACKUP"
        (cd "$FL" && git checkout -- "${BYPRODUCTS[@]}")
        echo "saved build byproducts to $BACKUP and reset them"
    fi
fi
unpatch "$SK" "$SK_PATCH"
run git -C "$FL" -c advice.detachedHead=false checkout --quiet --detach "$FLUTTER_TARGET"
run git -C "$FL" submodule update --init --quiet plugins/skia_canvas
[ "$DRY" = 1 ] || repatch "$SK" "$SK_PATCH"

if [ "$DRY" = 1 ]; then echo "dry run: nothing changed"; exit 0; fi
echo "after:  $(state)"
echo "to go back:"
if [ -n "$PREV_M_BRANCH" ]; then
    echo "  git -C $M reset --hard $PREV_M   # on branch $PREV_M_BRANCH (submodules are separate)"
else
    echo "  git -C $M checkout --detach $PREV_M"
fi
echo "  git -C $AF checkout --detach $PREV_AF; git -C $FL checkout --detach $PREV_FL   # unpatch/repatch around these"
