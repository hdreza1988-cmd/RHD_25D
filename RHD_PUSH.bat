
@echo off
setlocal DisableDelayedExpansion
cd /d "%~dp0"

title RHD PUSH

echo ========================================
echo                 RHD PUSH
echo ========================================
echo.

REM Check Git repository
git rev-parse --is-inside-work-tree >nul 2>&1
if errorlevel 1 (
    echo ERROR: This file must be inside your Git repository.
    goto FAIL
)

REM Detect current branch
for /f "delims=" %%B in ('git branch --show-current 2^>nul') do set "BRANCH=%%B"

if not defined BRANCH (
    echo ERROR: Could not detect current branch.
    goto FAIL
)

REM Check origin remote
git remote get-url origin >nul 2>&1
if errorlevel 1 (
    echo ERROR: Git remote origin is not configured.
    goto FAIL
)

echo Repository: %CD%
echo Branch: %BRANCH%
echo.
echo Current changes:
git status --short
echo.

REM Detect all uncommitted changes
set "HAS_CHANGES="

git diff --quiet
if errorlevel 1 set "HAS_CHANGES=YES"

git diff --cached --quiet
if errorlevel 1 set "HAS_CHANGES=YES"

for /f "delims=" %%F in ('git ls-files --others --exclude-standard') do set "HAS_CHANGES=YES"

REM Commit only when file changes exist
if not defined HAS_CHANGES goto PUSH

echo.
echo Changes will be staged, including deleted files.
echo.

choice /C YN /M "Stage changes and create a commit"
if errorlevel 2 goto PUSH

git add -A
if errorlevel 1 (
    echo ERROR: git add failed.
    goto FAIL
)

echo.
echo Files staged for commit:
git diff --cached --name-status
echo.

REM Prevent empty commits
git diff --cached --quiet
if not errorlevel 1 goto PUSH

set "COMMITMSG="
set /p "COMMITMSG=Commit message (blank = Update RHD project): "

if not defined COMMITMSG set "COMMITMSG=Update RHD project"

git commit -m "%COMMITMSG%"
if errorlevel 1 (
    echo ERROR: Commit failed.
    echo Your files remain safe on this computer.
    goto FAIL
)

echo.
echo Commit created successfully.

:PUSH
echo.
echo Checking and pushing branch %BRANCH% to GitHub...
echo.

git push -u origin "%BRANCH%"

if errorlevel 1 (
    echo.
    echo ERROR: Push failed.
    echo Any local commits remain safe.
    echo Fix the Git or network error and run this script again.
    echo Do NOT use force push.
    goto FAIL
)

echo.
echo ========================================
echo SUCCESS: Changes pushed to GitHub.
echo ========================================

pause
exit /b 0

:FAIL
echo.
echo RHD PUSH did not complete successfully.
pause
exit /b 1
