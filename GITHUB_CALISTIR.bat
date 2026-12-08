@echo off
powershell -NoExit -ExecutionPolicy Bypass -File "%~dp0github_setup_and_build.ps1" -RepoOwner "qpvale34" -RepoName "Nanogram" -Public
