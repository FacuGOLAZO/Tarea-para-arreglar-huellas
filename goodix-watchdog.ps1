# goodix-watchdog.ps1
# Run as Administrator / SYSTEM via Scheduled Task

$LogFile = "C:\Logs\goodix-watchdog.log"
$CheckInterval = 30  # seconds

function Write-Log($msg) {
    $line = "[$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')] $msg"
    Write-Host $line
    Add-Content -Path $LogFile -Value $line
}

function Get-GoodixDevice {
    return Get-PnpDevice | Where-Object {
        $_.FriendlyName -match "Goodix|fingerprint" -and
        $_.InstanceId -match "USB|HID"
    } | Select-Object -First 1
}

function Is-DriverWorking {
    $device = Get-GoodixDevice
    if ($null -eq $device) {
        Write-Log "[WARN] Goodix device not found."
        return $false
    }
    if ($device.Status -ne "OK") {
        Write-Log "[WARN] Goodix device status: $($device.Status) -- Problem code: $($device.ProblemCode)"
        return $false
    }
    return $true
}

function Reset-GoodixDriver {
    $device = Get-GoodixDevice
    if ($null -eq $device) {
        Write-Log "[ERROR] Cannot reset -- device not found."
        return
    }

    Write-Log "[INFO] Disabling Goodix device (ID: $($device.InstanceId))..."
    Disable-PnpDevice -InstanceId $device.InstanceId -Confirm:$false -ErrorAction SilentlyContinue
    Start-Sleep -Seconds 3

    Write-Log "[INFO] Re-enabling Goodix device..."
    Enable-PnpDevice -InstanceId $device.InstanceId -Confirm:$false -ErrorAction SilentlyContinue
    Start-Sleep -Seconds 5

    $check = Get-GoodixDevice
    if ($check -and $check.Status -eq "OK") {
        Write-Log "[OK] Driver recovered successfully."
    } else {
        Write-Log "[ERROR] Recovery failed. Status: $($check.Status)"
    }
}

# --- Setup log folder ---
New-Item -ItemType Directory -Force -Path (Split-Path $LogFile) | Out-Null

# --- Main loop ---
Write-Log "[INFO] Goodix watchdog started. Checking every ${CheckInterval}s."
while ($true) {
    if (-not (Is-DriverWorking)) {
        Write-Log "[WARN] Issue detected -- attempting reset..."
        Reset-GoodixDriver
    }
    Start-Sleep -Seconds $CheckInterval
}
