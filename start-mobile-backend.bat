@echo off
title YoUnMe Backend + Mobile Tunnel
cd /d "%~dp0services\api-nestjs"
start "YoUnMe NestJS API (8080)" cmd /k "set PORT=8080 && node dist/main.js"
timeout /t 3 /nobreak >nul
:loop
npx --yes localtunnel --port 8080 --subdomain younme-api-demo
timeout /t 3 /nobreak >nul
goto loop
