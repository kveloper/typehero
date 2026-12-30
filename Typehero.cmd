@echo off
setlocal
set "GAME=%~dp0typehero"
set "WEB=%~dp0build\typehero"
if /i "%~1"=="web" (
    if not exist "%WEB%\index.html" (
        echo Run Typehero.cmd build-web first.
        exit /b 1
    )
    echo Open http://127.0.0.1:8061/typehero/ in your browser. Press Ctrl+C to stop.
    python -m http.server 8061 --bind 127.0.0.1 --directory "%~dp0build"
    exit /b
)
if not defined GODOT set "GODOT=%USERPROFILE%\Documents\Godot\Godot_v4.7.2-stable_win64.exe"
if not exist "%GODOT%" (
    for %%G in (godot.exe) do set "GODOT=%%~$PATH:G"
)
if not exist "%GODOT%" (
    echo Set GODOT to the full path of the Godot 4.7.2 executable.
    exit /b 1
)
start "" /wait "%GODOT%" --headless --path "%GAME%" --import
if errorlevel 1 exit /b 1
if /i "%~1"=="build-web" (
    if exist "%~dp0.build\Godot\export_templates\4.7.2.stable\web_nothreads_release.zip" (
        set "APPDATA=%~dp0.build"
    )
    if not exist "%WEB%" mkdir "%WEB%"
    if not exist "%~dp0.build" mkdir "%~dp0.build"
    start "" /wait "%GODOT%" --headless --path "%GAME%" --log-file "%~dp0.build\web-export.log" --export-release Web
    if errorlevel 1 exit /b 1
    python -c "import pathlib, sys, zipfile; files = pathlib.Path(sys.argv[1]).glob('index.*'); zipfile.main(['-c', sys.argv[2], *map(str, files)])" "%WEB%" "%~dp0Typehero-Web.zip"
    if errorlevel 1 exit /b 1
    exit /b 0
)
if /i "%~1"=="test" (
    start "" /wait "%GODOT%" --headless --path "%GAME%" -s tests.gd
    if errorlevel 1 exit /b 1
    exit /b 0
)
start "" "%GODOT%" --path "%GAME%"
