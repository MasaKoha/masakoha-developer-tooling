---
name: repository-audit
description: リポジトリの状態（git・framework・package manager・CI・Secrets 候補・AI 設定ファイル・未コミット変更）を読み取り専用で監査しレポートする。公開前チェックや現状把握に使う。
---

# repository-audit

リポジトリを**一切変更せず**に現状を調査してレポートする Skill。

## 絶対ルール

- **読み取り専用**。ファイルの作成・編集・削除・`git` の状態変更（checkout / stash / commit 等）を一切行わない
- 使用してよいコマンドは参照系のみ（`git status` / `git remote -v` / `git branch` / `gh repo view` / `ls` / `grep` / `cat` 等）
- 発見した Secrets の**値そのものはレポートに書かない**。ファイルパスと種別のみ記載する

## 調査項目

### 1. Git

- remote 一覧（`git remote -v`）
- default branch（`git symbolic-ref refs/remotes/origin/HEAD --short`）
- current branch（`git branch --show-current`）
- 未コミット変更（`git status --porcelain` の件数と概要）
- Public / Private（`gh repo view --json visibility`。gh 不可なら N/A）

### 2. 技術スタック

- package manager: `pnpm-lock.yaml` / `yarn.lock` / `package-lock.json` / `Packages/manifest.json`(Unity) / `*.csproj`(dotnet) / `pyproject.toml` 等から判定
- framework: `ProjectSettings/ProjectVersion.txt`(Unity バージョン) / `package.json` の依存（vite, react, next 等）
- build command: `package.json` の `scripts.build` 等
- output directory: フレームワークの規約から推定

### 3. CI / AI 設定

- `.github/workflows/` の一覧と各ワークフローのトリガー
- `CLAUDE.md` / `AGENTS.md` の有無
- `.claude/skills/` / `.agents/skills/` の有無と内容（symlink かどうかも記載）

### 4. Secrets 候補スキャン

以下のパターンでファイル名・内容を検索し、**パスと種別のみ**列挙する。

- ファイル名: `.env*`, `*.pem`, `*.key`, `*secret*`, `appsettings.Development.json`
- 内容パターン（tracked ファイルのみ対象）:
  - `AKIA[0-9A-Z]{16}`（AWS Access Key）
  - `ghp_`, `github_pat_`（GitHub Token）
  - `sk-ant-`（Anthropic）、`sk-proj-`, `sk-[A-Za-z0-9]{20,}`（OpenAI）
  - `api[_-]?key`, `password`, `token`, `secret` を含む代入・定義行
  - Cloudflare: `CF_API_TOKEN`, 37文字英数のトークン形式
- 各検出に対し「gitignore 済みか」「コミット履歴に載っているか（`git ls-files` で tracked か）」を判定する

## レポート形式

リポジトリごとに Markdown セクションを作り、最後にサマリテーブルを付ける。
Secrets 候補が tracked ファイルで見つかった場合は **⚠️ 公開禁止** として最上部に警告を出す。
