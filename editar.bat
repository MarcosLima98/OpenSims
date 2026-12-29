@echo off
rem Abre o projeto no editor do Godot.
cd /d "%~dp0"
if not exist ferramentas\godot\godot.exe (
  echo Falta o Godot 4.8 em ferramentas\godot\godot.exe. Veja a parte do Windows no README.md
  pause
  exit /b 1
)
start "" ferramentas\godot\godot.exe --path jogo --editor %*
