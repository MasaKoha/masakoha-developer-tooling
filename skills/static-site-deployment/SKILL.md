---
name: static-site-deployment
description: 静的サイトのブランチ戦略に沿った CI/CD 構築・デプロイ手順。develop=development / release=production / feature/*=テストのみ。GitHub Actions の Reusable Workflow を前提とし、Cloudflare Pages / GitHub Pages / S3 / rsync / FTP に対応する。
---

# static-site-deployment

静的サイト（Vite / Next.js export / 素の HTML 等）のデプロイを標準化する Skill。

## ブランチ戦略（固定ルール）

| ブランチ | 環境 | 動作 |
|---|---|---|
| `develop` | `development` | lint / test / build / **deploy** |
| `release` | `production` | lint / test / build / **deploy** |
| `feature/*` | — | lint / test / build のみ。**デプロイ禁止** |

## 前提

- CI/CD は GitHub Actions を使う
- ワークフロー本体は `masakoha/masakoha-developer-tooling` の Reusable Workflow を `uses:` で参照する。各リポジトリには薄い caller だけを置く
- Secrets は GitHub **Environments**（`development` / `production`）に定義する。リポジトリ直下の Secrets やコードへの埋め込みは禁止
- 特定クラウド（AWS 等）に固定しない。デプロイ先は `deploy_target` 入力で切り替える

## 自動判定ルール

caller 側で明示指定がない場合、以下の順で自動判定する。

### package manager

1. `pnpm-lock.yaml` → pnpm
2. `yarn.lock` → yarn
3. `package-lock.json` → npm
4. いずれもなし → npm（`package.json` があれば）／ビルド不要サイトとして扱う

### build command

1. `package.json` の `scripts.build` があれば `<pm> run build`
2. なければビルドスキップ（リポジトリルートをそのまま成果物とする）

### output directory

1. caller の `output_dir` 入力
2. Vite 検出（`vite.config.*`）→ `dist`
3. Next.js 検出（`next.config.*`）→ `out`（`output: 'export'` 前提）
4. `build/` が生成されていれば `build`
5. フォールバック → `dist`

## デプロイ先 (`deploy_target`)

| 値 | 必要な Environment Secrets / Variables |
|---|---|
| `cloudflare-pages` | `CLOUDFLARE_API_TOKEN`, `CLOUDFLARE_ACCOUNT_ID`, var: `CLOUDFLARE_PROJECT_NAME` |
| `cloudflare-workers` | `CLOUDFLARE_API_TOKEN`, `CLOUDFLARE_ACCOUNT_ID`（`wrangler.toml` 必須。Worker + static assets + Durable Objects 構成用。環境分けは `wrangler_environment` 入力で `[env.*]` を指定） |
| `github-pages` | 不要（`GITHUB_TOKEN` + Pages 権限） |
| `s3` | `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, var: `S3_BUCKET`, `AWS_REGION` |
| `rsync` | `SSH_PRIVATE_KEY`, var: `RSYNC_TARGET`（例 `user@host:/var/www/site`） |
| `ftp` | `FTP_USERNAME`, `FTP_PASSWORD`, var: `FTP_SERVER`, `FTP_SERVER_DIR` |

新しいデプロイ先を追加する場合は Reusable Workflow に step を1つ足すだけで拡張できる構造を維持すること。

## 導入手順

1. 対象リポジトリのフレームワーク・package manager を確認する（[repository-audit](../repository-audit/SKILL.md) を使ってよい）
2. `templates/workflows/static-site-deploy.yml` を対象リポジトリの `.github/workflows/deploy.yml` にコピーし、`deploy_target` 等を設定する
3. GitHub 上で Environments（`development` / `production`）を作成し、上表の Secrets / Variables を登録する
4. `feature/*` ブランチを push して lint/test/build のみ走ることを確認する
5. `develop` へマージして development へのデプロイを確認、`release` へマージして production を確認する

## 禁止事項

- `feature/*` からのデプロイ
- Secrets のワークフローファイル直書き・コードへの埋め込み
- develop / release 以外のブランチへの本番系 Secrets の露出
