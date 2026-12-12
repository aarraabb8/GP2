@echo off
REM JordanSide - run the app as a local web server in DEMO mode (debug only).
REM Created by Claude on 2026-12-01 for UI testing. Safe to delete.
cd /d "%~dp0.."
echo Starting JordanSide demo web server on http://localhost:8787 ...
echo Output is also written to tool\run_demo_web.log
flutter --version > tool\run_demo_web.log 2>&1
set MAPS_ARG=
if exist maps.local.json set MAPS_ARG=--dart-define-from-file=maps.local.json
flutter run -d web-server --web-port 8787 --web-hostname localhost --dart-define=JORDANSIDE_DEMO=true --print-dtd %MAPS_ARG% >> tool\run_demo_web.log 2>&1
