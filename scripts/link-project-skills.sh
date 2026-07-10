#!/usr/bin/env bash
# $HOME/GitHub 直下の全 Git リポジトリの .claude/skills / .agents/skills へ Skills を symlink する。
# 再実行可能。既存の実体は上書きしない。submodule / worktree（.git がファイル）は除外する。
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SKILLS_DIR="$(cd "$SCRIPT_DIR/../skills" && pwd)"
TOOLING_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
GITHUB_ROOT="$HOME/GitHub"
DRY_RUN=false

for argument in "$@"; do
  case "$argument" in
    --dry-run) DRY_RUN=true ;;
    -h|--help)
      echo "Usage: $0 [--dry-run]"
      echo "  \$HOME/GitHub 配下の全リポジトリの .claude/skills と .agents/skills へ symlink する"
      exit 0
      ;;
    *) echo "Unknown option: $argument" >&2; exit 1 ;;
  esac
done

LINKED=0
SKIPPED=0
WARNED=0

link_skill() {
  local source_path="$1"
  local link_path="$2"

  if [ -L "$link_path" ] && [ "$(readlink "$link_path")" = "$source_path" ]; then
    SKIPPED=$((SKIPPED + 1))
    return 0
  fi

  if [ -e "$link_path" ] || [ -L "$link_path" ]; then
    echo "  [warn]  $link_path は既に存在します。上書きしません" >&2
    WARNED=$((WARNED + 1))
    return 0
  fi

  if [ "$DRY_RUN" = true ]; then
    echo "  [dry]   ln -s $source_path -> $link_path"
  else
    mkdir -p "$(dirname "$link_path")"
    ln -s "$source_path" "$link_path"
    echo "  [link]  $link_path"
  fi
  LINKED=$((LINKED + 1))
}

for repository_path in "$GITHUB_ROOT"/*/; do
  repository_path="${repository_path%/}"

  # 自分自身は除外
  if [ "$repository_path" = "$TOOLING_ROOT" ]; then
    continue
  fi
  # Git リポジトリのみ対象。.git がファイル（submodule / worktree）は除外
  if [ ! -d "$repository_path/.git" ]; then
    continue
  fi

  echo "== $(basename "$repository_path") =="
  for skill_path in "$SKILLS_DIR"/*/; do
    skill_name="$(basename "$skill_path")"
    link_skill "${skill_path%/}" "$repository_path/.claude/skills/$skill_name"
    link_skill "${skill_path%/}" "$repository_path/.agents/skills/$skill_name"
  done
done

echo ""
echo "完了: linked=$LINKED skipped=$SKIPPED warned=$WARNED (dry-run=$DRY_RUN)"
if [ "$WARNED" -gt 0 ]; then
  exit 2
fi
