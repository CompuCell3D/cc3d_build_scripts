param(
    [string]$CondaRoot,
    [switch]$SkipEnvironmentSetup
)

$ErrorActionPreference = 'Stop'

# Keep the release matrix in one obvious place.
$PythonVersions = @('3.12', '3.13', '3.14', '3.15')
$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$RecipeDir = Join-Path $ScriptDir 'conda-recipe'

function Resolve-CondaRoot {
    param([string]$RequestedRoot)

    if ($RequestedRoot) {
        return (Resolve-Path -LiteralPath $RequestedRoot).Path
    }

    if ($env:CONDA_EXE) {
        $exePath = (Resolve-Path -LiteralPath $env:CONDA_EXE).Path
        return (Split-Path -Parent (Split-Path -Parent $exePath))
    }

    $condaCommand = Get-Command conda.exe, conda.bat, conda -ErrorAction SilentlyContinue |
        Select-Object -First 1
    if ($condaCommand) {
        $candidate = (& $condaCommand.Source info --base 2>$null | Select-Object -Last 1).Trim()
        if ($candidate -and (Test-Path -LiteralPath $candidate)) {
            return (Resolve-Path -LiteralPath $candidate).Path
        }
    }

    throw 'Could not locate Conda. Pass -CondaRoot D:\path\to\miniforge3.'
}

$CondaRoot = Resolve-CondaRoot $CondaRoot
$CondaExe = Join-Path $CondaRoot 'Scripts\conda.exe'
$CondaBuildExe = Join-Path $CondaRoot 'Scripts\conda-build.exe'

if (-not (Test-Path -LiteralPath $CondaExe)) {
    throw "Conda executable not found: $CondaExe"
}
if (-not (Test-Path -LiteralPath $CondaBuildExe)) {
    throw "conda-build executable not found: $CondaBuildExe. Install conda-build in this Conda installation."
}
if (-not (Test-Path -LiteralPath $RecipeDir)) {
    throw "Recipe directory not found: $RecipeDir"
}

function Invoke-Conda {
    param([Parameter(ValueFromRemainingArguments = $true)][string[]]$Arguments)

    & $CondaExe @Arguments
    if ($LASTEXITCODE -ne 0) {
        throw "Conda command failed with exit code ${LASTEXITCODE}: conda $($Arguments -join ' ')"
    }
}

Write-Host "Conda root: $CondaRoot"
Write-Host "Recipe:    $RecipeDir"
Write-Host "Python:    $($PythonVersions -join ', ')"

foreach ($Version in $PythonVersions) {
    $EnvironmentName = "rr_$Version"
    $EnvironmentPrefix = Join-Path $CondaRoot "envs\$EnvironmentName"

    Write-Host "=== Python $Version ===" -ForegroundColor Cyan

    if (-not $SkipEnvironmentSetup) {
        if (-not (Test-Path -LiteralPath $EnvironmentPrefix)) {
            Invoke-Conda create -n $EnvironmentName -c conda-forge "python=$Version" 'numpy=2.5' pip -y
        } else {
            Write-Host "Reusing existing environment: $EnvironmentPrefix"
        }
        Invoke-Conda run -n $EnvironmentName python -m pip install libroadrunner antimony
        Invoke-Conda run -n $EnvironmentName python -m pip check
        # Keep single quotes inside the Python expression. On Windows, embedded
        # double quotes can be stripped while the argument crosses conda run.
        Invoke-Conda run -n $EnvironmentName python -c "import roadrunner, antimony; print('RoadRunner and Antimony imports OK')"
    }

    if (-not (Test-Path -LiteralPath $EnvironmentPrefix)) {
        throw "RoadRunner environment not found: $EnvironmentPrefix"
    }

    $env:RR_ENV_PREFIX = $EnvironmentPrefix
    & $CondaBuildExe $RecipeDir --python $Version -c conda-forge --no-anaconda-upload
    if ($LASTEXITCODE -ne 0) {
        throw "conda-build failed for Python $Version with exit code $LASTEXITCODE"
    }
}

Remove-Item Env:RR_ENV_PREFIX -ErrorAction SilentlyContinue
Write-Host 'All cc3d-network-solvers builds completed successfully.' -ForegroundColor Green
