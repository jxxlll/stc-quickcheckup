# Real Battery Health Module (/check/battery)
# Uses powercfg /batteryreport /xml and cleans up temporary XML immediately.

function Get-TeknisiBattery {
    $xmlPath = Join-Path $env:TEMP ("teknisi-bat-{0}.xml" -f ([guid]::NewGuid().ToString("N")))
    try {
        $null = & powercfg /batteryreport /xml /output $xmlPath 2>$null
        if (-not (Test-Path $xmlPath)) {
            return [PSCustomObject]@{
                Available       = $false
                DesignCapacity  = "N/A"
                FullCharge      = "N/A"
                CycleCount      = "N/A"
                HealthPct       = 0
                WearPct         = 0
                Message         = "No battery detected or powercfg failed."
            }
        }

        [xml]$doc = Get-Content -Path $xmlPath -Raw -ErrorAction Stop
        $bat = $doc.BatteryReport.Batteries.Battery | Select-Object -First 1
        if (-not $bat) {
            return [PSCustomObject]@{
                Available       = $false
                DesignCapacity  = "N/A"
                FullCharge      = "N/A"
                CycleCount      = "N/A"
                HealthPct       = 0
                WearPct         = 0
                Message         = "No battery entry found in report."
            }
        }

        $design = [double]$bat.DesignCapacity
        $full   = [double]$bat.FullChargeCapacity
        $cycles = if ($bat.CycleCount -and [int]$bat.CycleCount -gt 0) { [string]$bat.CycleCount } else { "0 (N/A)" }

        $healthPct = if ($design -gt 0) { [math]::Round(($full / $design) * 100, 1) } else { 0 }
        if ($healthPct -gt 100) { $healthPct = 100 }
        $wearPct = [math]::Round(100 - $healthPct, 1)

        return [PSCustomObject]@{
            Available       = $true
            DesignCapacity  = "{0:N0} mWh" -f $design
            FullCharge      = "{0:N0} mWh" -f $full
            CycleCount      = $cycles
            HealthPct       = $healthPct
            WearPct         = $wearPct
            Message         = "OK"
        }
    } finally {
        Remove-Item -Path $xmlPath -Force -ErrorAction SilentlyContinue
    }
}

if (-not $global:TeknisiGuiMode) {
    $bat = Get-TeknisiBattery
    Write-Host "`n=== TEKNISI CHECKUP: REAL BATTERY HEALTH ===" -ForegroundColor Cyan
    if (-not $bat.Available) {
        Write-Host $bat.Message -ForegroundColor Yellow
    } else {
        Write-Host ("Design Capacity      : {0}" -f $bat.DesignCapacity)
        Write-Host ("Full Charge Capacity : {0}" -f $bat.FullCharge)
        Write-Host ("Cycle Count          : {0}" -f $bat.CycleCount)
        Write-Host ("Battery Health       : {0}%" -f $bat.HealthPct) -ForegroundColor Green
        Write-Host ("Wear Level           : {0}%`n" -f $bat.WearPct)
    }
}
