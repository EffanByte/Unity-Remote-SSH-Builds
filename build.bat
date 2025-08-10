@echo off
setlocal enabledelayedexpansion

REM Default values
set REPO_URL=https://github.com/EffanByte/Prototype.git
set BRANCH=main
set PROJECT_NAME=Prototype
set WORKSPACE=C:\BuildWorkspace
set UNITY_PATH=C:\Program Files\Unity 6000.0.51f1\Editor\Unity.exe

REM Parse arguments
:parse
if "%~1"=="" goto :start
if "%~1"=="-branch" (
    set BRANCH=%~2
    shift
    shift
    goto :parse
)
if "%~1"=="-repo" (
    set REPO_URL=%~2
    shift
    shift
    goto :parse
)
if "%~1"=="-name" (
    set PROJECT_NAME=%~2
    shift
    shift
    goto :parse
)
shift
goto :parse

:start
echo Building project: %PROJECT_NAME%
echo Branch: %BRANCH%
echo Repository: %REPO_URL%

cd %WORKSPACE%

REM Clone or update repository
if not exist "%PROJECT_NAME%" (
    echo Cloning repository...
    git clone %REPO_URL% %PROJECT_NAME%
)

cd %PROJECT_NAME%
echo Switching to branch %BRANCH%...
git fetch origin
git checkout %BRANCH%
git pull origin %BRANCH%

echo Starting Unity build...
"%UNITY_PATH%" -quit -batchmode -nographics -projectPath "%WORKSPACE%\%PROJECT_NAME%" -activeBuildProfile "Assets\Settings\Build Profiles\WebProfile.asset" -build "Builds/Game/" -logFile "%WORKSPACE%\%PROJECT_NAME%\BuildLogs.txt"

echo Build complete. Check BuildLogs.txt for details.