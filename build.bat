
@echo off
setlocal EnableExtensions EnableDelayedExpansion

REM =========================
REM Defaults (edit if needed)
REM =========================
set "REPO_URL=git@github.com:EffanByte/Prototype.git"
set "BRANCH=main"
set "PROJECT_NAME=Prototype"
set "WORKSPACE=D:\Internshpit\Remote Unity Builds\Workspace"
set "UNITY_PATH=C:\Program Files\Unity 6000.0.51f1\Editor\Unity.exe"
set "SSH_KEY="  REM e.g. C:\Users\exter\.ssh\id_ed25519

REM =========================
REM Parse arguments
REM =========================
:parse
if "%~1"=="" goto :prepare_env
if /I "%~1"=="-branch"  ( set "BRANCH=%~2"       & shift & shift & goto :parse )
if /I "%~1"=="-repo"    ( set "REPO_URL=%~2"     & shift & shift & goto :parse )
if /I "%~1"=="-name"    ( set "PROJECT_NAME=%~2" & shift & shift & goto :parse )
if /I "%~1"=="-sshkey"  ( set "SSH_KEY=%~2"      & shift & shift & goto :parse )
shift
goto :parse

REM =========================
REM Prepare git/ssh environment
REM =========================
:prepare_env
if not "%SSH_KEY%"=="" (
    if not exist "%SSH_KEY%" (
        echo [ERROR] SSH key not found: %SSH_KEY%
        exit /b 1
    )
    for %%I in ("%SSH_KEY%") do set "SSH_KEY_ABS=%%~fI"
    set "SSH_KEY_UNIX=!SSH_KEY_ABS:\=/!"
    set "GIT_SSH_COMMAND=ssh -i !SSH_KEY_UNIX! -o IdentitiesOnly=yes -o StrictHostKeyChecking=accept-new"
) else (
    set "GIT_SSH_COMMAND=ssh -o StrictHostKeyChecking=accept-new"
)

REM =========================
REM Repo update/clone
REM =========================
set "PROJECT_PATH=%WORKSPACE%\%PROJECT_NAME%"
if not exist "%WORKSPACE%" mkdir "%WORKSPACE%" 1>nul 2>nul
cd /d "%WORKSPACE%" || (echo [ERROR] Cannot cd to "%WORKSPACE%" & exit /b 1)

if exist "%PROJECT_NAME%\." (
    echo [INFO] Found existing folder: "%PROJECT_PATH%"

    if not exist "%PROJECT_PATH%\.git\" (
        echo [ERROR] Existing folder is not a Git repository: "%PROJECT_PATH%"
        echo         Delete it or use a different -name.
        exit /b 1
    )

    cd /d "%PROJECT_PATH%" || (echo [ERROR] Cannot cd into "%PROJECT_PATH%" & exit /b 1)

    REM Simpler: get origin URL via config (avoids FOR/backtick quirks)
    for /f "usebackq delims=" %%u in (`git config --get remote.origin.url`) do set "CUR_REMOTE=%%u"
    if not defined CUR_REMOTE (
        echo [ERROR] Could not read remote.origin.url
        exit /b 1
    )

    if /I not "%CUR_REMOTE%"=="%REPO_URL%" (
        echo [INFO] Updating origin remote to "%REPO_URL%"
        git remote set-url origin "%REPO_URL%" || (echo [ERROR] git remote set-url failed & exit /b 1)
    )

    echo [INFO] Fetching latest from origin...
    git fetch origin || (echo [ERROR] git fetch failed & exit /b 1)

    echo [INFO] Checking out branch "%BRANCH%"...
    git checkout "%BRANCH%" || (echo [ERROR] git checkout failed (branch may not exist) & exit /b 1)

    echo [INFO] Pulling latest on "%BRANCH%"...
    git pull origin "%BRANCH%" || (echo [ERROR] git pull failed & exit /b 1)

) else (
    echo [INFO] No existing folder. Cloning repository via SSH...
    git clone "%REPO_URL%" "%PROJECT_NAME%" || (echo [ERROR] git clone failed & exit /b 1)
    cd /d "%PROJECT_PATH%" || (echo [ERROR] Cannot cd into "%PROJECT_PATH%" after clone & exit /b 1)

    echo [INFO] Switching to branch "%BRANCH%"...
    git checkout "%BRANCH%" 2>nul || (
        git checkout -b "%BRANCH%" "origin/%BRANCH%" || (echo [ERROR] git checkout %BRANCH% failed & exit /b 1)
    )
)

REM =========================
REM Unity build
REM =========================
echo [INFO] Preparing Unity build...
if not exist "%UNITY_PATH%" (
    echo [ERROR] UNITY_PATH not found:
    echo         %UNITY_PATH%
    exit /b 1
)

echo [INFO] Starting Unity build...
echo [INFO] Project: "%PROJECT_PATH%"
echo [INFO] Unity:   "%UNITY_PATH%"

"%UNITY_PATH%" ^
  -quit -batchmode -nographics ^
  -projectPath "%PROJECT_PATH%" ^
  -activeBuildProfile "Assets\Settings\Build Profiles\WebProfile.asset" ^
  -build "Builds/Game/" ^
  -logFile "%PROJECT_PATH%\BuildLogs.txt"

set "BUILD_ERR=%ERRORLEVEL%"
if not "%BUILD_ERR%"=="0" (
    echo [ERROR] Unity build failed with exit code %BUILD_ERR%
    echo [INFO] Check log: "%PROJECT_PATH%\BuildLogs.txt"
    exit /b %BUILD_ERR%
)

echo [SUCCESS] Build complete. See "%PROJECT_PATH%\BuildLogs.txt".
exit /b 0
