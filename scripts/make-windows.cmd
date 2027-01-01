@echo off
rem Run on Windows, from a Visual Studio x64 prompt with Clang and Blood on PATH.
rem The Mac callbacks are linked whatever the target, so the Mac and Linux files
rem are left out of the copy that gets built.
setlocal
cd /d "%~dp0.."
set "work=build\windows"
if exist "%work%" rmdir /s /q "%work%"
mkdir "%work%\src" "%work%\assets\icons" dist\windows 2>nul
copy package.blood "%work%" >nul
copy package.lock "%work%" >nul
copy assets\icons\porte.ico "%work%\assets\icons" >nul
copy src\*.blood "%work%\src" >nul
del "%work%\src\mac*.blood" "%work%\src\linux*.blood" "%work%\src\e2e.blood"
cd "%work%"
blood build porte.win.main --release -o ..\..\dist\windows\porte.exe
