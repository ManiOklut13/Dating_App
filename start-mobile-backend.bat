@echo off
title YoUnMe Backend + Cloudflare HTTPS Tunnel
cd /d "%~dp0services\api-nestjs"
start "YoUnMe NestJS API (8080)" cmd /k "set PORT=8080 && node dist/main.js"
timeout /t 3 /nobreak >nul
npx --yes cloudflared tunnel --url http://127.0.0.1:8080 --no-autoupdate
pause
