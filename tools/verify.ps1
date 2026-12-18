#!/usr/bin/env pwsh
[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $false

$repoRoot = Split-Path -Parent $PSScriptRoot
$solution = 'Mercado.slnx'
$invariant = [System.Globalization.CultureInfo]::InvariantCulture

function Invoke-CommandChecked {
    param(
        [Parameter(Mandatory)][string]$FilePath,
        [Parameter(Mandatory)][string[]]$Arguments
    )

    Write-Host ("  > {0} {1}" -f $FilePath, ($Arguments -join ' '))
    & $FilePath @Arguments
    $exitCode = $LASTEXITCODE
    if ($exitCode -ne 0) {
        throw ("'{0}' terminou com código de saída {1}." -f $FilePath, $exitCode)
    }
}

function Get-SolutionProjects {
    param(
        [Parameter(Mandatory)][string]$SolutionPath
    )

    [xml]$solutionXml = Get-Content -LiteralPath $SolutionPath -Raw -Encoding UTF8
    $projects = @(
        $solutionXml.SelectNodes('//Project') |
            ForEach-Object { $_.GetAttribute('Path').Replace([char]92, '/') } |
            Where-Object { $_ -ne '' }
    )
    return $projects
}

function Invoke-TestProject {
    param(
        [Parameter(Mandatory)][string]$RelativeProject,
        [Parameter(Mandatory)][string]$ResultsRoot
    )

    $segments = @($RelativeProject.Split('/') | Where-Object { $_ -ne '' })
    $projectPath = Join-Path $repoRoot ($segments -join [System.IO.Path]::DirectorySeparatorChar)
    $projectName = [System.IO.Path]::GetFileNameWithoutExtension($projectPath)
    $resultDirectory = Join-Path $ResultsRoot $projectName

    Invoke-CommandChecked -FilePath 'dotnet' -Arguments @(
        'test', $projectPath,
        '--no-build',
        '--no-restore',
        '--configuration', 'Release',
        '--results-directory', $resultDirectory,
        '--logger', 'trx;LogFileName=result.trx'
    )

    $trxPath = Join-Path $resultDirectory 'result.trx'
    if (-not (Test-Path -LiteralPath $trxPath)) {
        throw ("Projeto de teste '{0}' não gerou resultado TRX; não foi possível conferir a contagem de testes." -f $RelativeProject)
    }

    [xml]$trx = Get-Content -LiteralPath $trxPath -Raw -Encoding UTF8
    $counters = $trx.SelectSingleNode('//Counters')
    $total = if ($null -ne $counters) { [int]$counters.GetAttribute('total') } else { 0 }
    if ($total -le 0) {
        throw ("Projeto de teste '{0}' não contém nenhum teste." -f $RelativeProject)
    }
}

$steps = [System.Collections.Generic.List[object]]::new()
function Add-VerifyStep {
    param(
        [Parameter(Mandatory)][string]$Name,
        [Parameter(Mandatory)][scriptblock]$Action
    )

    $steps.Add([pscustomobject]@{ Name = $Name; Action = $Action })
}

Add-VerifyStep -Name 'restore' -Action {
    Invoke-CommandChecked -FilePath 'dotnet' -Arguments @('restore', $solution, '--locked-mode', '--force')
}

Add-VerifyStep -Name 'build' -Action {
    Invoke-CommandChecked -FilePath 'dotnet' -Arguments @(
        'build', $solution,
        '--no-restore',
        '--configuration', 'Release',
        '--warnaserror'
    )
}

Add-VerifyStep -Name 'format' -Action {
    Invoke-CommandChecked -FilePath 'dotnet' -Arguments @(
        'format', $solution,
        '--verify-no-changes',
        '--no-restore'
    )
}

Add-VerifyStep -Name 'tests' -Action {
    $solutionPath = Join-Path $repoRoot $solution
    $testProjects = @(
        Get-SolutionProjects -SolutionPath $solutionPath |
            Where-Object { $_.StartsWith('tests/', [System.StringComparison]::OrdinalIgnoreCase) } |
            Sort-Object
    )

    if ($testProjects.Count -eq 0) {
        Write-Host '  Nenhum projeto de teste na solução; passo de testes sem o que executar.'
        return
    }

    $resultsRoot = Join-Path $repoRoot 'artifacts/test-results'
    if (Test-Path -LiteralPath $resultsRoot) {
        Remove-Item -LiteralPath $resultsRoot -Recurse -Force
    }
    New-Item -ItemType Directory -Force -Path $resultsRoot | Out-Null

    foreach ($testProject in $testProjects) {
        Invoke-TestProject -RelativeProject $testProject -ResultsRoot $resultsRoot
    }
}

Push-Location -LiteralPath $repoRoot
try {
    $failed = $false
    $results = [System.Collections.Generic.List[object]]::new()

    foreach ($step in $steps) {
        if ($failed) {
            $results.Add([pscustomobject]@{
                Step = $step.Name
                Result = 'não executado'
                DurationSeconds = $null
            })
            continue
        }

        Write-Host ("==> {0}" -f $step.Name)
        $stopwatch = [System.Diagnostics.Stopwatch]::StartNew()
        $result = 'ok'
        try {
            & $step.Action
        }
        catch {
            $result = 'falhou'
            $failed = $true
            Write-Host ("ERRO no passo '{0}': {1}" -f $step.Name, $_.Exception.Message) -ForegroundColor Red
        }
        finally {
            $stopwatch.Stop()
        }

        $results.Add([pscustomobject]@{
            Step = $step.Name
            Result = $result
            DurationSeconds = $stopwatch.Elapsed.TotalSeconds
        })
    }

    Write-Host ''
    Write-Host 'Resumo da verificação:'
    Write-Host ("{0,-10} {1,-14} {2}" -f 'Passo', 'Resultado', 'Duração (s)')
    foreach ($result in $results) {
        $duration = if ($null -eq $result.DurationSeconds) {
            '-'
        }
        else {
            ([double]$result.DurationSeconds).ToString('0.00', $invariant)
        }
        Write-Host ("{0,-10} {1,-14} {2}" -f $result.Step, $result.Result, $duration)
    }

    if ($failed) {
        exit 1
    }
    exit 0
}
finally {
    Pop-Location
}
