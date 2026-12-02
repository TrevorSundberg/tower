@echo off
setlocal
cmd /d /c exit 0
rem Supply a freshly extracted kit and a new scratch directory on the same volume.
set "kit=%~f1"
if "%~2"=="" exit /b 2
if exist "%~2" exit /b 2
mkdir "%~2"
if not "%errorlevel%"=="0" exit /b 1
pushd "%~2"
if not "%errorlevel%"=="0" exit /b 1
copy "%kit%\fixtures\location_vertex.tower" "vertex input.tower" >nul
if not "%errorlevel%"=="0" exit /b 1
copy "%kit%\fixtures\location_fragment.tower" "fragment input.tower" >nul
if not "%errorlevel%"=="0" exit /b 1
"%kit%\towerc.exe" "vertex input.tower" --target vulkan1.1 --shader-stage vertex --entry vertex --jobs 1 -o "vertex output.spv"
if not "%errorlevel%"=="0" exit /b 1
"%kit%\towerc.exe" "fragment input.tower" --target vulkan1.1 --shader-stage fragment --entry pixel --jobs 4 -o "fragment output.spv"
if not "%errorlevel%"=="0" exit /b 1
"%kit%\spirv-val.exe" --target-env vulkan1.1 "vertex output.spv"
if not "%errorlevel%"=="0" exit /b 1
"%kit%\spirv-val.exe" --target-env vulkan1.1 "fragment output.spv"
if not "%errorlevel%"=="0" exit /b 1
"%kit%\fixtures\check.exe" edit
if not "%errorlevel%"=="0" exit /b 1
"%kit%\towerc.exe" edited.tower --target vulkan1.1 --shader-stage fragment --entry pixel -o "fragment output.spv"
if not "%errorlevel%"=="0" exit /b 1
"%kit%\spirv-val.exe" --target-env vulkan1.1 "fragment output.spv"
if not "%errorlevel%"=="0" exit /b 1
cmd /d /c mklink /H root_alias.tower "vertex input.tower"
if not "%errorlevel%"=="0" exit /b 1
cmd /d /c mklink /H import_alias.tower "%kit%\share\tower\library\graphics\flat_location.tower"
if not "%errorlevel%"=="0" exit /b 1
for %%F in (root_alias.tower import_alias.tower) do (
    "%kit%\towerc.exe" "vertex input.tower" --target vulkan1.1 --shader-stage vertex --entry vertex -o %%F 2>%%F.log
    if not errorlevel 1 exit /b 1
)

echo import missing_shader_module; > invalid.tower
"%kit%\towerc.exe" invalid.tower --target vulkan1.1 --shader-stage fragment --entry pixel -o "fragment output.spv" 2>invalid.log
if not errorlevel 1 exit /b 1
rem In a private kit copy, force a real subprocess to reject the assembled binary.
cmd /d /c exit 0
mkdir fault
if not "%errorlevel%"=="0" exit /b 1
xcopy /q /e /i "%kit%\share" fault\share >nul
if not "%errorlevel%"=="0" exit /b 1
copy "%kit%\towerc.exe" fault\ >nul
if not "%errorlevel%"=="0" exit /b 1
copy "%kit%\spirv-as.exe" fault\ >nul
if not "%errorlevel%"=="0" exit /b 1
copy "%kit%\spirv-as.exe" fault\spirv-val.exe >nul
if not "%errorlevel%"=="0" exit /b 1
fault\towerc.exe "fragment input.tower" --target vulkan1.1 --shader-stage fragment --entry pixel -o "fragment output.spv" 2>validator.log
if "%errorlevel%"=="0" exit /b 1
"%kit%\fixtures\check.exe" verify
if not "%errorlevel%"=="0" exit /b 1
copy "%kit%\fixtures\fire_vertex.tower" "fire input.tower" >nul
if not "%errorlevel%"=="0" exit /b 1
set "fireflags=--target vulkan1.1 --shader-stage vertex --entry fire_vertex"
"%kit%\towerc.exe" "fire input.tower" %fireflags% --jobs 1 -o "fire output.spv"
if not "%errorlevel%"=="0" exit /b 1
"%kit%\spirv-val.exe" --target-env vulkan1.1 "fire output.spv"
if not "%errorlevel%"=="0" exit /b 1
"%kit%\fixtures\check.exe" fire-edits
if not "%errorlevel%"=="0" exit /b 1
copy "fire output.spv" "fire stock.spv" >nul
if not "%errorlevel%"=="0" exit /b 1
"%kit%\towerc.exe" "fire edited.tower" %fireflags% --jobs 4 -o "fire output.spv"
if not "%errorlevel%"=="0" exit /b 1
"%kit%\spirv-val.exe" --target-env vulkan1.1 "fire output.spv"
if not "%errorlevel%"=="0" exit /b 1
"%kit%\fixtures\check.exe" fire-edited
if not "%errorlevel%"=="0" exit /b 1
"%kit%\towerc.exe" "fire unsupported.tower" %fireflags% -o "fire output.spv" 2>"fire refusal.log"
if not "%errorlevel%"=="1" exit /b 1
"%kit%\fixtures\check.exe" fire-refused
if not "%errorlevel%"=="0" exit /b 1
"%kit%\fixtures\check.exe" fire-edited
if not "%errorlevel%"=="0" exit /b 1
echo Fractional stock, edited replacement and zero divisor refusal passed.
if exist twr*.tmp exit /b 1
if exist out*.tmp exit /b 1
echo Both pinned stages, source edit, replacement, source aliases and validation failure passed.
popd
exit /b 0
