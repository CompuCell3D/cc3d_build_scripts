
@echo off
setlocal EnableExtensions EnableDelayedExpansion

REM conda-build sets PY_VER (for example, 3.12). Keep a fallback for manual use.
if not defined PY_VER set "PY_VER=3.12"
if not defined SP_DIR (
    echo ERROR: SP_DIR is not defined by conda-build.
    exit /b 1
)

REM Prefer an explicit environment path. Otherwise locate the active Conda
REM installation through CONDA_EXE and find the conventional RR environment.
if defined RR_ENV_PREFIX (
    set "rr_prefix=%RR_ENV_PREFIX%"
) else (
    if defined CONDA_EXE (
        for %%I in ("%CONDA_EXE%") do set "conda_root=%%~dpI.."
    )
    if not defined conda_root if defined CONDA_PREFIX (
        for %%I in ("%CONDA_PREFIX%") do set "conda_root=%%~dpI.."
    )
    if not defined conda_root (
        echo ERROR: Cannot locate Conda. Set RR_ENV_PREFIX to the RR environment path.
        exit /b 1
    )
    for %%I in ("!conda_root!") do set "conda_root=%%~fI"
    if exist "!conda_root!\envs\rr_%PY_VER%\Lib\site-packages" (
        set "rr_prefix=!conda_root!\envs\rr_%PY_VER%"
    ) else if exist "!conda_root!\envs\rr_python%PY_VER%\Lib\site-packages" (
        set "rr_prefix=!conda_root!\envs\rr_python%PY_VER%"
    ) else (
        echo ERROR: Could not find rr_%PY_VER% or rr_python%PY_VER% under !conda_root!\envs.
        echo        Set RR_ENV_PREFIX to the environment containing libroadrunner and antimony.
        exit /b 1
    )
)

set "source_site_packages=%rr_prefix%\Lib\site-packages"
if not exist "%source_site_packages%" set "source_site_packages=%rr_prefix%\lib\python\site-packages"
for %%P in (antimony roadrunner) do (
    if not exist "%source_site_packages%\%%P" (
        echo ERROR: Missing %source_site_packages%\%%P
        exit /b 1
    )
)

echo Copying RoadRunner and Antimony from %source_site_packages%
xcopy /e /k /h /i /y "%source_site_packages%\antimony" "%SP_DIR%\antimony"
if errorlevel 2 exit /b 1
xcopy /e /k /h /i /y "%source_site_packages%\roadrunner" "%SP_DIR%\roadrunner"
if errorlevel 2 exit /b 1

endlocal


