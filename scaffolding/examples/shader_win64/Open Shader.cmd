@echo off
setlocal DisableDelayedExpansion
pushd "%~dp0."
if errorlevel 1 exit /b 1
setlocal EnableDelayedExpansion
set "vertex="
set "fragment="
set /p "vertex="<triangle.id
set /p "fragment="<color.id
if not defined vertex goto missing
if not defined fragment goto missing
".\tower_vulkan_window.exe" --shaders triangle.spv !vertex! color.spv !fragment! %*
set "rc=!errorlevel!"
popd
exit /b !rc!
:missing
echo Missing shader identity. Rebuild the stage on Linux. 1>&2
popd
exit /b 1
