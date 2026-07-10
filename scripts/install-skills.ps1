<#
.SYNOPSIS
  ユーザーレベル ($HOME/.claude/skills, $HOME/.codex/skills) へ Skills を junction で配置する。
  再実行可能（既に正しい junction があればスキップ）。既存の実体は上書きしない。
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
$targetRoots = @(
    (Join-Path $HOME ".claude\skills"),
    (Join-Path $HOME ".codex\skills")
)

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
        # 既に正しい junction / symlink → スキップ
        if ($item.LinkType -and $item.Target -contains $SourcePath) {
            Write-Host "  [skip]  $LinkPath (linked)"
            $script:skipped++
            return
        }
        # 実体または別リンク → 上書きしない
        Write-Warning "  $LinkPath は既に存在します。上書きしません（手動で確認してください）"
        $script:warned++
        return
    }

    if ($DryRun) {
        Write-Host "  [dry]   junction $SourcePath -> $LinkPath"
    }
    else {
        New-Item -ItemType Junction -Path $LinkPath -Target $SourcePath | Out-Null
        Write-Host "  [link]  $LinkPath"
    }
    $script:linked++
}

foreach ($targetRoot in $targetRoots) {
    Write-Host "== $targetRoot =="
    if (-not $DryRun -and -not (Test-Path $targetRoot)) {
        New-Item -ItemType Directory -Path $targetRoot -Force | Out-Null
    }
    Get-ChildItem -Directory $skillsDirectory | ForEach-Object {
        New-SkillLink -SourcePath $_.FullName -LinkPath (Join-Path $targetRoot $_.Name)
    }
}

Write-Host ""
Write-Host "完了: linked=$linked skipped=$skipped warned=$warned (dry-run=$($DryRun.IsPresent))"
if ($warned -gt 0) {
    exit 2
}
