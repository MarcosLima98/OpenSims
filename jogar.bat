@echo off
rem Abre o OpenSim no Windows.
cd /d "%~dp0"
if not exist ferramentas\godot\godot.exe (
  echo Falta o Godot 4.8 em ferramentas\godot\godot.exe. Veja a parte do Windows no README.md
  pause
  exit /b 1
)
if not exist jogo\.godot\imported (
  echo Preparando a arte. So na primeira vez, leva alguns minutos...
  ferramentas\godot\godot_console.exe --headless --path jogo --import >nul 2>&1
)
start "" ferramentas\godot\godot.exe --path jogo %*
