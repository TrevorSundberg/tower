@echo off
setlocal
pushd "%~dp0."
if errorlevel 1 exit /b 1
".\tower_vulkan_window.exe" --generated-draw %*
if not "%errorlevel%"=="0" goto done
".\check_frames.exe"
:done
set "rc=%errorlevel%"
popd
exit /b %rc%
