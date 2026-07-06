@echo off
chcp 65001 >nul
"C:\Users\Administrator\AppData\Local\Programs\Python\Python311\pythonw.exe" "D:\OpenClaw\data\.openclaw\workspace\queue_daemon.py" > "D:\OpenClaw\data\.openclaw\runtime\queue_daemon.out" 2> "D:\OpenClaw\data\.openclaw\runtime\queue_daemon.err"