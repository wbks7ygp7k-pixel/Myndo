@echo off
setlocal
cd /d "%~dp0apps\flutter"

if not exist pubspec.yaml (
  echo.
  echo NAPAKA: Ne najdem apps\flutter\pubspec.yaml.
  echo Paket mora biti kopiran v glavno mapo myndo_alpha_0_1.
  echo.
  pause
  exit /b 1
)

echo [1/3] Posodabljam pakete...
call flutter pub get
if errorlevel 1 goto :error

echo.
echo [2/3] Preverjam projekt...
call flutter analyze
if errorlevel 1 goto :error

echo.
echo [3/3] Zaganjam Myndo...
call flutter run -d windows

echo.
echo Myndo se je ustavil.
pause
exit /b 0

:error
echo.
echo ZAGON NI USPEL. Napaka je izpisana zgoraj.
echo Okno bo ostalo odprto, da lahko naredis posnetek zaslona.
pause
exit /b 1
