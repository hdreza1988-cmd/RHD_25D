@echo off
setlocal
cd /d "%~dp0"

echo ========================================
echo                 RHD PUSH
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
git status --short
echo.

git diff --quiet
set "TRACKED_CHANGES=%errorlevel%"
git diff --cached --quiet
set "STAGED_CHANGES=%errorlevel%"

for /f %%A in ('git ls-files --others --exclude-standard') do set "UNTRACKED=YES"

if "%TRACKED_CHANGES%"=="0" if "%STAGED_CHANGES%"=="0" if not defined UNTRACKED (
    echo No changes to commit or push.
    pause
    exit /b 0
)

echo The changes above will be staged, including deleted files.
echo.
choice /C YN /M "Continue and prepare these changes for GitHub"
if errorlevel 2 (
    echo Cancelled. Nothing was changed.
    pause
    exit /b 0
)

git add -A
if errorlevel 1 (
    echo ERROR: git add failed.
    pause
    exit /b 1
)

echo.
echo Changes staged for this commit:
git diff --cached --name-status
echo.

set "COMMITMSG="
set /p "COMMITMSG=Enter commit message (leave blank for 'Update RHD project'): "
if not defined COMMITMSG set "COMMITMSG=Update RHD project"

git commit -m "%COMMITMSG%"
if errorlevel 1 (
    echo ERROR: Commit failed. Review the message above.
    pause
    exit /b 1
)

echo.
echo Pushing branch %BRANCH% to origin...
git push origin "%BRANCH%"
if errorlevel 1 (
    echo ERROR: Push failed. Your commit remains safely on this computer.
    echo Do not use force push. Review the error before trying again.
    pause
    exit /b 1
)

echo.
echo SUCCESS: Changes pushed to GitHub.
pause
