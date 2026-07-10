<#
.SYNOPSIS
  $HOME/GitHub 直下の全 Git リポジトリの .claude/skills / .agents/skills へ Skills を junction で配置する。
  再実行可能。既存の実体は上書きしない。submodule / worktree（.git がファイル）は除外する。
.PARAMETER DryRun
  実際には変更せず、実行内容だけ表示する。
#>
[CmdletBinding()]
param(
    [switch]$DryRun
)

$ErrorActionPreference = "Stop"

$scriptDirectory = Split-Path -Parent $MyInvocation.MyCommand.Path
$skillsDirectory = Resolve-Path (Join-Path $scriptDirectory "..\skills")
$toolingRoot = Resolve-Path (Join-Path $scriptDirectory "..")
$githubRoot = Join-Path $HOME "GitHub"

$linked = 0
$skipped = 0
$warned = 0

function New-SkillLink {
    param(
        [string]$SourcePath,
        [string]$LinkPath
    )

    if (Test-Path $LinkPath) {
        $item = Get-Item $LinkPath -Force
        if ($item.LinkType -and $item.Target -contains $SourcePath) {
            $script:skipped++
            return
        }
        Write-Warning "  $LinkPath は既に存在します。上書きしません"
        $script:warned++
        return
    }

    if ($DryRun) {
        Write-Host "  [dry]   junction $SourcePath -> $LinkPath"
    }
    else {
        $parentDirectory = Split-Path -Parent $LinkPath
        if (-not (Test-Path $parentDirectory)) {
            New-Item -ItemType Directory -Path $parentDirectory -Force | Out-Null
        }
        New-Item -ItemType Junction -Path $LinkPath -Target $SourcePath | Out-Null
        Write-Host "  [link]  $LinkPath"
    }
    $script:linked++
}

Get-ChildItem -Directory $githubRoot | ForEach-Object {
    $repositoryPath = $_.FullName

    # 自分自身は除外
    if ($repositoryPath -eq $toolingRoot.Path) {
        return
    }
    # .git がディレクトリのリポジトリのみ対象（submodule / worktree は .git がファイル）
    if (-not (Test-Path (Join-Path $repositoryPath ".git") -PathType Container)) {
        return
    }

    Write-Host "== $($_.Name) =="
    Get-ChildItem -Directory $skillsDirectory | ForEach-Object {
        New-SkillLink -SourcePath $_.FullName -LinkPath (Join-Path $repositoryPath ".claude\skills\$($_.Name)")
        New-SkillLink -SourcePath $_.FullName -LinkPath (Join-Path $repositoryPath ".agents\skills\$($_.Name)")
    }
}

Write-Host ""
Write-Host "完了: linked=$linked skipped=$skipped warned=$warned (dry-run=$($DryRun.IsPresent))"
if ($warned -gt 0) {
    exit 2
}
