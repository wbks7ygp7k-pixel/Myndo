@echo off
cd /d "%~dp0backend"
if not exist .env (
  copy .env.example .env >nul
  echo.
  echo Ustvarjena je backend\.env. Vanjo dodaj svoj OPENAI_API_KEY in nato znova zazeni datoteko.
  notepad .env
  pause
  exit /b
)
node src\server.js
pause
