@echo off
REM FC3D Daily Prediction - runs at 18:00
powershell -ExecutionPolicy Bypass -File "D:\OpenClaw\data\.openclaw\workspace\scripts\daily-predict.ps1" -Mode predict > "D:\OpenClaw\data\.openclaw\workspace\data\prediction-latest.txt" 2>&1
