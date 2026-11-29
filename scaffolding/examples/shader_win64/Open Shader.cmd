@echo off
setlocal DisableDelayedExpansion
pushd "%~dp0."
if errorlevel 1 exit /b 1
setlocal EnableDelayedExpansion
set "module=color"
:scan
if "%~1"=="" goto identities
if "%~1"=="--push-colors" set "module=color_regions_push"
shift
goto scan
:identities
set "vertex="
set "fragment="
set /p "vertex="<triangle.id
set /p "fragment="<"!module!.id"
if not defined vertex goto missing
if not defined fragment goto missing
".\tower_vulkan_window.exe" --shaders triangle.spv !vertex! "!module!.spv" !fragment! %*
set "rc=!errorlevel!"
popd
exit /b !rc!
:missing
echo Missing shader identity. Rebuild the stage on Linux. 1>&2
popd
exit /b 1
