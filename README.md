# masakoha-developer-tooling

Claude Code / Codex が共通利用する Skills・テンプレート・Reusable Workflow の集約リポジトリ。
`$HOME/GitHub` 配下の全リポジトリに symlink / junction で配布する。

## 構成

```
skills/                     # Claude Code / Codex 共通 Skills
  static-site-deployment/   # 静的サイトのデプロイ規約と手順
  repository-audit/         # リポジトリの読み取り専用監査
templates/                  # 新規リポジトリ用テンプレート
  CLAUDE.md.template
  AGENTS.md.template
  workflows/                # Reusable Workflow の呼び出し例
scripts/                    # インストール・リンク用スクリプト (bash / PowerShell)
.github/workflows/          # Reusable Workflows (他リポジトリから uses: で参照)
```

## セットアップ

### ユーザーレベルに Skills をインストール

`~/.claude/skills/` と `~/.codex/skills/` へ symlink を張る。

```bash
./scripts/install-skills.sh --dry-run   # 事前確認
./scripts/install-skills.sh             # 実行（再実行可能）
```

Windows (junction 使用):

```powershell
./scripts/install-skills.ps1 -DryRun
./scripts/install-skills.ps1
```

### 各リポジトリに Skills をリンク

`$HOME/GitHub` 直下の全 Git リポジトリの `.claude/skills/` / `.agents/skills/` へリンクする。

```bash
./scripts/link-project-skills.sh --dry-run
./scripts/link-project-skills.sh
```

## デプロイ規約 (static-site-deployment)

| ブランチ | 環境 | 動作 |
|---|---|---|
| `develop` | development | lint / test / build / deploy |
| `release` | production | lint / test / build / deploy |
| `feature/*` | — | lint / test / build のみ（デプロイなし） |

- Secrets は GitHub **Environments**（`development` / `production`）に置く
- デプロイ先は Cloudflare Pages / Cloudflare Workers / GitHub Pages / S3 / rsync / FTP に拡張可能（AWS 固定にしない）
- package manager / build command / output directory は自動判定（明示指定で上書き可）

呼び出し例は `templates/workflows/` を参照。

## セキュリティ

- Secrets（API キー・トークン・`.env` 等）のコミット禁止
- 公開前に `skills/repository-audit` の手順で secrets スキャンを行うこと

## License

MIT
