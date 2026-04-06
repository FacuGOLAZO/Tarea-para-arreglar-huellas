# Goodix Fingerprint Watchdog — Guía de despliegue

## ¿Qué hace?
Script que monitorea el driver de la huella dactilar Goodix cada 30 segundos.
Si detecta que el driver falló, lo deshabilita y rehabilita automáticamente.
Corre como servicio en background bajo la cuenta SYSTEM.

---

## Archivos
| Archivo | Descripción |
|---|---|
| `goodix-watchdog.ps1` | Script principal del watchdog |
| `setup-goodix-watchdog.bat` | Instalador (registra la tarea programada) |

---

## Instalación manual (un equipo)

1. Copiar `goodix-watchdog.ps1` a `C:\Scripts\`
2. Ejecutar `setup-goodix-watchdog.bat` **como Administrador**
3. Verificar que la tarea quedó corriendo:
   ```powershell
   Get-ScheduledTask -TaskName "GoodixWatchdog" | Select-Object State, LastRunTime, LastTaskResult
   ```
   - `State` debe ser **Running**
   - `LastTaskResult` debe ser **0**
4. Revisar el log: `C:\Logs\goodix-watchdog.log`

---

## Despliegue por GPO

### Paso 1 — Compartir los archivos en red
1. Copiar ambos archivos a un share accesible por los equipos del dominio, por ejemplo:
   ```
   \\servidor\sysvol\latinsecurities.ar\scripts\goodix\
   ```

### Paso 2 — Crear la GPO
1. Abrir **Group Policy Management** (`gpmc.msc`)
2. Crear una nueva GPO, por ejemplo: `Goodix Watchdog Deploy`
3. Vincularla a la OU que contiene los equipos afectados

### Paso 3 — Configurar la tarea programada via GPO
En la GPO, ir a:
```
Computer Configuration
  → Preferences
    → Control Panel Settings
      → Scheduled Tasks
```
- Click derecho → **New → Scheduled Task (At least Windows 7)**
- Configurar:
  - **Action:** Create
  - **Name:** GoodixWatchdog
  - **Run As:** SYSTEM
  - **Run with highest privileges:** ✅
  - **Trigger:** At startup
  - **Action (tarea):**
    - Program: `powershell.exe`
    - Arguments: `-ExecutionPolicy Bypass -NonInteractive -WindowStyle Hidden -File "C:\Scripts\goodix-watchdog.ps1"`

### Paso 4 — Copiar el script a los equipos via GPO
En la misma GPO, ir a:
```
Computer Configuration
  → Preferences
    → Windows Settings
      → Files
```
- **Source:** `\\servidor\sysvol\latinsecurities.ar\scripts\goodix\goodix-watchdog.ps1`
- **Destination:** `C:\Scripts\goodix-watchdog.ps1`
- **Action:** Replace

### Paso 5 — (Opcional) Crear carpeta de destino via GPO
En:
```
Computer Configuration
  → Preferences
    → Windows Settings
      → Folders
```
- Crear carpeta `C:\Scripts` si no existe

---

## Verificación post-despliegue

En cualquier equipo afectado, correr en PowerShell como admin:
```powershell
# Ver estado de la tarea
Get-ScheduledTask -TaskName "GoodixWatchdog" | Select-Object State, LastRunTime, LastTaskResult

# Ver últimas líneas del log
Get-Content C:\Logs\goodix-watchdog.log -Tail 20
```

---

## Desinstalar
```powershell
Stop-ScheduledTask -TaskName "GoodixWatchdog"
Unregister-ScheduledTask -TaskName "GoodixWatchdog" -Confirm:$false
Remove-Item "C:\Scripts\goodix-watchdog.ps1" -Force
```

---

## Notas
- El script no toca nada si el driver está funcionando bien
- El log crece con el tiempo — considerar limpieza periódica o log rotation
- Testeado en Windows 10/11 con driver Goodix USB/HID
