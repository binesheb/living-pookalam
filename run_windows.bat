@echo off
setlocal
cd /d "%~dp0"

echo Checking Python runtime...
python runtime_check.py
if errorlevel 1 goto python_version_failed

echo Checking repository state...
git rev-parse --is-inside-work-tree >nul 2>&1
if errorlevel 1 goto deps

echo Checking unfinished Git operations...
git diff --name-only --diff-filter=U | findstr . >nul
if not errorlevel 1 goto repair
if exist .git\MERGE_HEAD goto repair
if exist .git\rebase-merge goto repair
if exist .git\rebase-apply goto repair
if exist .git\CHERRY_PICK_HEAD goto repair

echo Checking for local changes before update...
git status --porcelain --untracked-files=all | findstr . >nul
if not errorlevel 1 goto local_changes

echo Checking trusted update source...
for /f "delims=" %%R in ('git remote get-url origin 2^>nul') do set "ORIGIN_URL=%%R"
if "%ORIGIN_URL%"=="https://github.com/binesheb/living-pookalam.git" goto trusted_origin
if "%ORIGIN_URL%"=="git@github.com:binesheb/living-pookalam.git" goto trusted_origin
if "%ORIGIN_URL%"=="ssh://git@github.com/binesheb/living-pookalam.git" goto trusted_origin
echo Untrusted Git origin detected. Automatic update was skipped to protect the installation.
goto deps

:trusted_origin
set "CURRENT_BRANCH="
for /f "delims=" %%B in ('git branch --show-current') do set "CURRENT_BRANCH=%%B"
if not "%CURRENT_BRANCH%"=="main" (
    echo Checkout is not on main. Automatic update skipped.
    goto deps
)
echo Checking for updates...
git fetch origin main
if errorlevel 1 goto deps
git merge --ff-only origin/main
if not errorlevel 1 goto deps

echo Normal update failed. Keeping current version.
goto deps

:local_changes
echo Local changes detected. Automatic update was skipped to preserve local work.
echo Review the working tree and use the documented manual update process when ready.
goto deps

:repair
echo Unfinished Git operation detected.
echo Automatic recovery was skipped to avoid overwriting local work.
echo Resolve or abort the Git operation manually, then run the application again.
goto deps

:deps
if not exist .venv python -m venv .venv
if errorlevel 1 goto deps_failed
call .venv\Scripts\activate.bat
if errorlevel 1 goto deps_failed
python -m pip install --upgrade pip
if errorlevel 1 goto deps_failed
python -m pip install -r requirements.txt
if errorlevel 1 goto deps_failed
python launcher.py
if errorlevel 1 goto app_failed
pause
exit /b 0

:python_version_failed
echo Python 3.11 or newer is required. Install Python 3.11+ and ensure the python command is on PATH.
pause
exit /b 1

:deps_failed
echo Dependency setup failed. The application was not started.
echo Review the error above, fix the environment, and run the launcher again.
pause
exit /b 1

:app_failed
echo The application exited with an error.
pause
exit /b 1
