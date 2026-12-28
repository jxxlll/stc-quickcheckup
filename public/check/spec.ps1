# System Spec, WLAN & BitLocker Module (/check/spec)
# Targets Windows PowerShell 5.1 with zero external dependencies.

function Get-TeknisiSpec {
    $cpu = Get-CimInstance -ClassName Win32_Processor -ErrorAction SilentlyContinue | Select-Object -First 1
    $cs  = Get-CimInstance -ClassName Win32_ComputerSystem -ErrorAction SilentlyContinue | Select-Object -First 1
    $bios = Get-CimInstance -ClassName Win32_BIOS -ErrorAction SilentlyContinue | Select-Object -First 1
    $ramSticks = @(Get-CimInstance -ClassName Win32_PhysicalMemory -ErrorAction SilentlyContinue)

    $cpuName = if ($cpu) { $cpu.Name.Trim() } else { "Unknown CPU" }
    $cpuDetail = if ($cpu) {
        "{0} Cores / {1} Threads @ {2:N2} GHz" -f $cpu.NumberOfCores, $cpu.NumberOfLogicalProcessors, ($cpu.MaxClockSpeed / 1000)
    } else { "—" }

    $ramTotalGb = if ($cs -and $cs.TotalPhysicalMemory) {
        "{0:N1} GB" -f ($cs.TotalPhysicalMemory / 1GB)
    } else { "Unknown" }
    $ramSpeed = if ($ramSticks.Count -gt 0 -and $ramSticks[0].Speed) { "$($ramSticks[0].Speed) MHz" } else { "Unknown Speed" }
    $ramDetail = "{0} Slot(s) populated • {1}" -f $ramSticks.Count, $ramSpeed

    # Storage & SMART
    $diskModel = "Unknown Disk"
    $diskHealth = "—"
    try {
        $disk = Get-PhysicalDisk -ErrorAction Stop | Sort-Object DeviceId | Select-Object -First 1
        if ($disk) {
            $sizeGb = [math]::Round($disk.Size / 1GB, 0)
            $diskModel = "{0} ({1} GB {2})" -f $disk.FriendlyName, $sizeGb, $disk.BusType
            $smart = $disk | Get-StorageReliabilityCounter -ErrorAction SilentlyContinue
            if ($smart -and $null -ne $smart.Temperature) {
                $diskHealth = "Health: {0} • Temp: {1}°C" -f $disk.HealthStatus, $smart.Temperature
            } else {
                $diskHealth = "Health: {0} • Media: {1}" -f $disk.HealthStatus, $disk.MediaType
            }
        }
    } catch {
        $wmiDisk = Get-CimInstance -ClassName Win32_DiskDrive -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($wmiDisk) {
            $diskModel = $wmiDisk.Model
            $diskHealth = "Status: $($wmiDisk.Status)"
        }
    }

    $modelStr = if ($cs) { "{0} {1}" -f $cs.Manufacturer, $cs.Model } else { "Unknown Model" }
    $serialStr = if ($bios) { "SN: {0} • BIOS: {1}" -f $bios.SerialNumber, $bios.SMBIOSBIOSVersion } else { "SN: —" }

    # WLAN
    $wlanState = "Disconnected"
    $wlanAdapter = "No Wi-Fi Adapter Found"
    $wlanDetail = "—"
    try {
        $netshOut = netsh wlan show interfaces 2>$null
        if ($LASTEXITCODE -eq 0 -and $netshOut) {
            $props = @{}
            foreach ($line in $netshOut) {
                if ($line -match '^\s*([^:]+?)\s*:\s*(.+)$') {
                    $props[$matches[1].Trim()] = $matches[2].Trim()
                }
            }
            if ($props["Description"]) { $wlanAdapter = $props["Description"] }
            if ($props["State"]) { $wlanState = $props["State"].ToUpper() }
            if ($props["SSID"]) {
                $sig = if ($props["Signal"]) { $props["Signal"] } else { "?" }
                $rad = if ($props["Radio type"]) { $props["Radio type"] } else { "" }
                $wlanDetail = "SSID: {0} • {1} • {2}" -f $props["SSID"], $sig, $rad
            } elseif ($props["Physical address"]) {
                $wlanDetail = "MAC: $($props['Physical address'])"
            }
        }
    } catch { }

    if ($wlanAdapter -eq "No Wi-Fi Adapter Found") {
        $adapter = Get-NetAdapter -Physical -ErrorAction SilentlyContinue | Where-Object { $_.Name -match 'Wi-Fi|WLAN|Wireless' } | Select-Object -First 1
        if ($adapter) {
            $wlanAdapter = $adapter.InterfaceDescription
            $wlanState = $adapter.Status
            $wlanDetail = "MAC: $($adapter.MacAddress)"
        }
    }

    # BitLocker
    $blBadge = "UNKNOWN"
    $blStatus = "Unable to query BitLocker"
    $blDetail = "Run as Admin or check: manage-bde -status"
    try {
        $bl = Get-BitLockerVolume -MountPoint $env:SystemDrive -ErrorAction Stop
        if ($bl) {
            $blBadge = if ($bl.ProtectionStatus -eq 'On') { "ON" } else { "OFF" }
            $blStatus = "{0} ({1})" -f $bl.VolumeStatus, $bl.LockStatus
            $protectors = ($bl.KeyProtector | ForEach-Object { $_.KeyProtectorType }) -join ", "
            if (-not $protectors) { $protectors = "None" }
            $blDetail = "{0}% • {1} • Protectors: {2}" -f $bl.EncryptionPercentage, $bl.EncryptionMethod, $protectors
        }
    } catch {
        $blBadge = "ADMIN REQ"
        $blStatus = "Permission denied"
        $blDetail = "Run PowerShell as Administrator or use manage-bde -status"
    }

    return [PSCustomObject]@{
        CpuName          = $cpuName
        CpuDetail        = $cpuDetail
        RamTotal         = $ramTotalGb
        RamDetail        = $ramDetail
        DiskModel        = $diskModel
        DiskHealth       = $diskHealth
        Model            = $modelStr
        Serial           = $serialStr
        WlanState        = $wlanState
        WlanAdapter      = $wlanAdapter
        WlanDetail       = $wlanDetail
        BitLockerBadge   = $blBadge
        BitLockerStatus  = $blStatus
        BitLockerDetail  = $blDetail
    }
}

if (-not $global:TeknisiGuiMode) {
    $spec = Get-TeknisiSpec
    Write-Host "`n=== TEKNISI CHECKUP: SYSTEM SPEC, WLAN & BITLOCKER ===" -ForegroundColor Cyan
    Write-Host ("CPU       : {0} ({1})" -f $spec.CpuName, $spec.CpuDetail)
    Write-Host ("RAM       : {0} ({1})" -f $spec.RamTotal, $spec.RamDetail)
    Write-Host ("Storage   : {0} | {1}" -f $spec.DiskModel, $spec.DiskHealth)
    Write-Host ("Model/SN  : {0} | {1}" -f $spec.Model, $spec.Serial)
    Write-Host ("WLAN      : [{0}] {1} | {2}" -f $spec.WlanState, $spec.WlanAdapter, $spec.WlanDetail)
    Write-Host ("BitLocker : [{0}] {1} | {2}`n" -f $spec.BitLockerBadge, $spec.BitLockerStatus, $spec.BitLockerDetail)
}
