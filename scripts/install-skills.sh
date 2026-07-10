#!/usr/bin/env bash
# ユーザーレベル (~/.claude/skills, ~/.codex/skills) へ Skills を symlink する。
# 再実行可能（既に正しいリンクがあればスキップ）。既存の実体は上書きしない。
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SKILLS_DIR="$(cd "$SCRIPT_DIR/../skills" && pwd)"
DRY_RUN=false

for argument in "$@"; do
  case "$argument" in
    --dry-run) DRY_RUN=true ;;
    -h|--help)
      echo "Usage: $0 [--dry-run]"
      echo "  skills/ 配下を ~/.claude/skills と ~/.codex/skills へ symlink する"
      exit 0
      ;;
    *) echo "Unknown option: $argument" >&2; exit 1 ;;
  esac
done

TARGET_ROOTS=("$HOME/.claude/skills" "$HOME/.codex/skills")
LINKED=0
SKIPPED=0
WARNED=0

link_skill() {
  local source_path="$1"
  local link_path="$2"

  # 既に正しい symlink → スキップ（再実行可能性の担保）
  if [ -L "$link_path" ] && [ "$(readlink "$link_path")" = "$source_path" ]; then
    echo "  [skip]  $link_path (linked)"
    SKIPPED=$((SKIPPED + 1))
    return 0
  fi

  # 実体または別リンクが存在 → 上書きせず警告のみ
  if [ -e "$link_path" ] || [ -L "$link_path" ]; then
    echo "  [warn]  $link_path は既に存在します。上書きしません（手動で確認してください）" >&2
    WARNED=$((WARNED + 1))
    return 0
  fi

  if [ "$DRY_RUN" = true ]; then
    echo "  [dry]   ln -s $source_path -> $link_path"
  else
    ln -s "$source_path" "$link_path"
    echo "  [link]  $link_path"
  fi
  LINKED=$((LINKED + 1))
}

for target_root in "${TARGET_ROOTS[@]}"; do
  echo "== $target_root =="
  if [ "$DRY_RUN" = false ]; then
    mkdir -p "$target_root"
  fi
  for skill_path in "$SKILLS_DIR"/*/; do
    skill_name="$(basename "$skill_path")"
    link_skill "${skill_path%/}" "$target_root/$skill_name"
  done
done

echo ""
echo "完了: linked=$LINKED skipped=$SKIPPED warned=$WARNED (dry-run=$DRY_RUN)"
if [ "$WARNED" -gt 0 ]; then
  exit 2
fi
