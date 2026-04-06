@echo off
:: setup-goodix-watchdog.bat
:: Ejecutar como Administrador
:: Registra la tarea programada del Goodix Watchdog

echo [*] Copiando script a C:\Scripts...
if not exist "C:\Scripts" mkdir "C:\Scripts"
copy /Y "%~dp0goodix-watchdog.ps1" "C:\Scripts\goodix-watchdog.ps1"

echo [*] Registrando tarea programada...
powershell.exe -ExecutionPolicy Bypass -NonInteractive -Command ^
  "$action = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument '-ExecutionPolicy Bypass -NonInteractive -WindowStyle Hidden -File ""C:\Scripts\goodix-watchdog.ps1""';" ^
  "$trigger = New-ScheduledTaskTrigger -AtStartup;" ^
  "$settings = New-ScheduledTaskSettingsSet -ExecutionTimeLimit 0 -RestartCount 3 -RestartInterval (New-TimeSpan -Minutes 1);" ^
  "$principal = New-ScheduledTaskPrincipal -UserId 'SYSTEM' -LogonType ServiceAccount -RunLevel Highest;" ^
  "Register-ScheduledTask -TaskName 'GoodixWatchdog' -Action $action -Trigger $trigger -Settings $settings -Principal $principal -Force;"

echo [*] Iniciando tarea...
powershell.exe -Command "Start-ScheduledTask -TaskName 'GoodixWatchdog'"

echo.
echo [OK] Listo. El watchdog esta corriendo y arrancara automaticamente con el sistema.
echo      Log en: C:\Logs\goodix-watchdog.log
pause
