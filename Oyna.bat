@echo off
rem Gaziantep3D
cd /d "%~dp0"
set "G=motor\Godot_v4.8-stable_win64.exe"
if not exist "%G%" echo Godot 4.8 bulunamadi: %G% & echo Kurulum icin README.md dosyasina bakin. & pause & exit /b 1
if not exist "oyun\veri\arazi.bin" echo Oyun verisi bulunamadi: oyun\veri & echo Kurulum icin README.md dosyasina bakin. & pause & exit /b 1
rem Cizim onbellegi guncellemelerle sisebilir; 110 MB'i gecerse yenilenir (oyun kendisi yeniden olusturur)
for %%F in ("%APPDATA%\Godot\app_userdata\Antep Bisiklet\vulkan\*.cache") do if %%~zF GTR 110000000 del "%%F"
if not exist "oyun\.godot\imported" echo Ilk acilis: dokular hazirlaniyor, birkac dakika surebilir... & "%G%" --headless --path oyun --import
start "" "%G%" --path oyun
