@echo off
chcp 65001 >nul
cd /d "%~dp0"
echo === EBG-AN00 一键 root（需要 Git Bash 的 bash 在 PATH） ===
bash "%~dp0oneclick.sh" %*
pause
