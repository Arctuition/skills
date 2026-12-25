#!/bin/bash
# Bring the main arcsite_x checkout to a superproject ref, ready for an Android build.
# Usage: sync.sh [-n] [superproject-ref=origin/develop] [flutter-ref]
#        sync.sh [-n] --restore
#   -n           dry run: check everything and print what would happen, change nothing.
#   flutter-ref  arcsite_flutter branch (on origin) or commit to test, e.g. a PR branch.
#                Default: the commit the superproject pins.
#   --restore    put every repo back on the branch or commit it was on before the first sync.
# Everything is checked out detached, so no local branch is moved.
# Build byproducts in arcsite_flutter (generated_bindings.dart, pubspec.lock files) are saved
# to $STATE_DIR/backups/ and reset. Any other local change stops the script before anything moves.
set -euo pipefail
. "$(dirname "$0")/common.sh"

DRY=0
if [ "${1:-}" = "-n" ]; then DRY=1; shift; fi
RESTORE=0
if [ "${1:-}" = "--restore" ]; then RESTORE=1; shift; fi
REF="${1:-origin/develop}"
FLUTTER_REF="${2:-}"
M="$ARCX_MAIN"
AF="$M/app_framework"
FL="$M/arcsite_flutter"
BYPRODUCTS=(lib/generated_bindings.dart pubspec.lock scripts/pubspec.lock)

run() { if [ "$DRY" = 1 ]; then echo "  would run: $*"; else "$@"; fi; }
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
# Submodules of arcsite_flutter (skia_canvas and the bundled assets).
flutter_submodules() { git config -f "$FL/.gitmodules" --get-regexp '\.path$' | awk '{print $2}'; }
initialized() { [ -e "$1/.git" ]; }

position() { echo "$(git -C "$1" rev-parse HEAD) $(git -C "$1" branch --show-current)"; }
# Per-repo notes live in that repo's git dir: "original" is where it was before the first sync,
# "synced" is where the last sync left it.
note() { echo "$(git -C "$1" rev-parse --absolute-git-dir)/arcx-verify-$2"; }
remember() {
    if [ "$DRY" = 1 ]; then return; fi
    local original synced
    original=$(note "$1" original); synced=$(note "$1" synced)
    # Still where the last sync left it: the first note is the one to go back to.
    if [ -f "$original" ] && [ -f "$synced" ] && [ "$(position "$1")" = "$(cat "$synced")" ]; then return; fi
    position "$1" > "$original"
}
mark_synced() { if [ "$DRY" = 0 ]; then position "$1" > "$(note "$1" synced)"; fi; }
switch() { run git -C "$1" -c submodule.recurse=false -c advice.detachedHead=false checkout --quiet "${@:2}"; }
restore() {
    local original sha branch
    original=$(note "$1" original)
    if [ ! -f "$original" ]; then return; fi
    read -r sha branch < "$original"
    if [ -n "$branch" ]; then switch "$1" "$branch"; else switch "$1" --detach "$sha"; fi
    if [ "$DRY" = 1 ]; then return; fi
    if [ "$(git -C "$1" rev-parse HEAD)" != "$sha" ]; then echo "note: $branch in $1 has moved since the sync (was $sha)"; fi
    rm -f "$original" "$(note "$1" synced)"
}
reset_byproducts() {
    local changed backup
    changed=$(cd "$FL" && git diff --name-only -- "${BYPRODUCTS[@]}")
    if [ -z "$changed" ]; then return; fi
    backup="$STATE_DIR/backups/arcsite_flutter-byproducts-$(date +%Y%m%d-%H%M%S).patch"
    if [ "$DRY" = 1 ]; then
        echo "  would save and reset build byproducts: $(echo $changed)"
    else
        mkdir -p "$STATE_DIR/backups"
        (cd "$FL" && git diff -- "${BYPRODUCTS[@]}") > "$backup"
        (cd "$FL" && git checkout -- "${BYPRODUCTS[@]}")
        echo "saved build byproducts to $backup and reset them"
    fi
}
state() {
    local r
    for r in "$M" "$AF" "$FL" $(flutter_submodules | sed "s|^|$FL/|"); do
        if initialized "$r"; then echo "  ${r#"$(dirname "$M")/"}: $(git -C "$r" rev-parse --short HEAD) [$(git -C "$r" branch --show-current)]"; fi
    done
}

echo "before:"; state

if [ "$RESTORE" = 1 ]; then
    if [ ! -f "$(note "$M" original)" ]; then echo "nothing to restore: no sync recorded in $M"; exit 1; fi
else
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
fi

# Check every repo before moving any of them.
require_clean "$M"
require_clean "$AF"
require_clean "$FL" "${BYPRODUCTS[@]}"
for p in $(flutter_submodules); do
    if initialized "$FL/$p"; then require_clean "$FL/$p"; fi
done

if [ "$RESTORE" = 1 ]; then
    # The superproject goes last: its note is what says there is something to restore.
    for p in $(flutter_submodules); do
        if initialized "$FL/$p"; then restore "$FL/$p"; fi
    done
    reset_byproducts
    restore "$FL"
    restore "$AF"
    run git -C "$AF" submodule update --init --quiet
    restore "$M"
    if [ "$DRY" = 1 ]; then echo "dry run: nothing changed"; exit 0; fi
    echo "after:"; state
    exit 0
fi

# superproject (submodules are moved below, one by one)
remember "$M"
switch "$M" --detach "$REF_SHA"
mark_synced "$M"

# app_framework
remember "$AF"
switch "$AF" --detach "$APPFW_SHA"
mark_synced "$AF"
run git -C "$AF" submodule update --init --quiet

# arcsite_flutter and its submodules (skia_canvas, plus the blocks and drawings bundled in the App)
remember "$FL"
reset_byproducts
switch "$FL" --detach "$FLUTTER_TARGET"
mark_synced "$FL"
for p in $(flutter_submodules); do
    if initialized "$FL/$p"; then remember "$FL/$p"; fi
    run git -C "$FL" submodule update --init --quiet "$p"
    if [ "$DRY" = 0 ]; then mark_synced "$FL/$p"; fi
done

if [ "$DRY" = 1 ]; then echo "dry run: nothing changed"; exit 0; fi
echo "after:"; state
echo "to go back to where the checkout was before the first sync: $0 --restore"
