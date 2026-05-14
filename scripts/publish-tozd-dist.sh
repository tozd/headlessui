#!/usr/bin/env bash
set -euo pipefail

# Build @headlessui/vue from the current branch and publish the result to the
# `tozd-dist` branch as a flat, installable package. Consumers can then add:
#
#   "@headlessui/vue": "github:tozd/headlessui#tozd-dist"
#
# to their package.json.

SOURCE_BRANCH="tozd"
TARGET_BRANCH="tozd-dist"
PKG_DIR="packages/@headlessui-vue"

REPO_ROOT="$(git rev-parse --show-toplevel)"
cd "$REPO_ROOT"

current_branch="$(git rev-parse --abbrev-ref HEAD)"
if [[ "$current_branch" != "$SOURCE_BRANCH" ]]; then
  echo "Error: must run from '$SOURCE_BRANCH' branch (currently on '$current_branch')." >&2
  exit 1
fi

if ! git diff-index --quiet HEAD --; then
  echo "Error: working tree is not clean. Commit or stash changes first." >&2
  exit 1
fi

source_sha="$(git rev-parse HEAD)"
source_short="$(git rev-parse --short HEAD)"

echo "==> Installing dependencies"
npm install

echo "==> Building @headlessui/vue"
npm run build --workspace=@headlessui/vue

if [[ ! -d "$PKG_DIR/dist" ]]; then
  echo "Error: build did not produce $PKG_DIR/dist" >&2
  exit 1
fi

# Make sure the target branch exists (as an orphan if new).
if ! git show-ref --verify --quiet "refs/heads/$TARGET_BRANCH"; then
  echo "==> Creating orphan branch '$TARGET_BRANCH'"
  empty_tree="$(git mktree </dev/null)"
  initial_commit="$(git commit-tree "$empty_tree" -m "Initialize $TARGET_BRANCH")"
  git branch "$TARGET_BRANCH" "$initial_commit"
fi

WORKTREE_DIR="$(mktemp -d -t headlessui-tozd-dist-XXXXXX)"
cleanup() {
  git worktree remove --force "$WORKTREE_DIR" >/dev/null 2>&1 || rm -rf "$WORKTREE_DIR"
  git worktree prune >/dev/null 2>&1 || true
}
trap cleanup EXIT

echo "==> Preparing worktree for '$TARGET_BRANCH'"
git worktree add "$WORKTREE_DIR" "$TARGET_BRANCH" >/dev/null

# Clear everything in the worktree except .git.
find "$WORKTREE_DIR" -mindepth 1 -maxdepth 1 ! -name '.git' -exec rm -rf {} +

echo "==> Copying package contents"
cp "$PKG_DIR/package.json" "$WORKTREE_DIR/"
[[ -f "$PKG_DIR/README.md" ]] && cp "$PKG_DIR/README.md" "$WORKTREE_DIR/"
[[ -f "$PKG_DIR/LICENSE" ]]   && cp "$PKG_DIR/LICENSE"   "$WORKTREE_DIR/"
[[ -f "$PKG_DIR/CHANGELOG.md" ]] && cp "$PKG_DIR/CHANGELOG.md" "$WORKTREE_DIR/"
cp -R "$PKG_DIR/dist" "$WORKTREE_DIR/dist"

echo "==> Committing to '$TARGET_BRANCH'"
(
  cd "$WORKTREE_DIR"
  git add -A
  if git diff --cached --quiet; then
    echo "No changes to commit."
    exit 0
  fi
  git commit -m "Build @headlessui/vue from ${SOURCE_BRANCH}@${source_short}

Source commit: ${source_sha}
"
)

echo
echo "Done. Push with:"
echo "  git push origin $TARGET_BRANCH"
