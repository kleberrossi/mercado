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

function Get-MsBuildProperty {
    param(
        [Parameter(Mandatory)][string]$RelativeProject,
        [Parameter(Mandatory)][string]$Name
    )

    $output = & dotnet msbuild $RelativeProject "-getProperty:$Name" -nologo
    $exitCode = $LASTEXITCODE
    if ($exitCode -ne 0) {
        throw ("'dotnet msbuild' avaliou '{0}' com código de saída {1}." -f $RelativeProject, $exitCode)
    }

    $value = ($output | Out-String).Trim()
    $isBoolean = $value -eq '' -or $value.Equals('true', [System.StringComparison]::OrdinalIgnoreCase) -or $value.Equals('false', [System.StringComparison]::OrdinalIgnoreCase)
    if (-not $isBoolean) {
        throw ("Valor inesperado para a propriedade '{0}' do projeto '{1}': {2}" -f $Name, $RelativeProject, $value)
    }

    return $value
}

function Test-IsTestProject {
    param(
        [Parameter(Mandatory)][string]$RelativeProject
    )

    $value = Get-MsBuildProperty -RelativeProject $RelativeProject -Name 'IsTestProject'
    return $value.Equals('true', [System.StringComparison]::OrdinalIgnoreCase)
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
            Where-Object { Test-IsTestProject -RelativeProject $_ } |
            Sort-Object
    )

    if ($testProjects.Count -eq 0) {
        Write-Host '  Nenhum projeto de teste na solução; passo de testes sem o que executar.'
        return
    }

    foreach ($testProject in $testProjects) {
        Invoke-CommandChecked -FilePath 'dotnet' -Arguments @(
            'test',
            '--project', $testProject,
            '--no-build',
            '--no-restore',
            '--configuration', 'Release',
            '--minimum-expected-tests', '1'
        )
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
