@echo off
setlocal
cd /d "%~dp0"

echo ========================================
echo                 RHD PULL
echo ========================================

git rev-parse --is-inside-work-tree >nul 2>&1
if errorlevel 1 (
    echo ERROR: This file must be inside your Git repository.
    pause
    exit /b 1
)

for /f %%B in ('git branch --show-current') do set "BRANCH=%%B"
if not defined BRANCH (
    echo ERROR: Could not detect the current Git branch.
    pause
    exit /b 1
)

echo Current branch: %BRANCH%
echo.
echo Checking local changes...

git status --porcelain
if errorlevel 1 (
    echo ERROR: Could not read Git status.
    pause
    exit /b 1
)

for /f %%A in ('git status --porcelain') do set "LOCAL_CHANGES=YES"
if defined LOCAL_CHANGES (
    echo.
    echo STOP: Your local working tree has changes.
    echo Commit or safely back them up before pulling.
    echo This script will not overwrite or stash your work automatically.
    pause
    exit /b 1
)

echo.
echo Fetching latest changes from GitHub...
git fetch origin
if errorlevel 1 (
    echo ERROR: Fetch failed. Check your connection and GitHub login.
    pause
    exit /b 1
)

echo.
echo This will update local branch %BRANCH% using fast-forward only.
echo It will not create a merge commit or overwrite uncommitted changes.
echo.
choice /C YN /M "Continue with pull"
if errorlevel 2 (
    echo Cancelled. No pull was performed.
    pause
    exit /b 0
)

git pull --ff-only origin "%BRANCH%"
if errorlevel 1 (
    echo.
    echo ERROR: Pull could not be completed safely.
    echo Your local branch may have diverged from GitHub.
    echo No force operation was attempted. Review the Git message.
    pause
    exit /b 1
)

echo.
echo SUCCESS: Local project is up to date with GitHub.
pause
