# Portable Webcam & Shutter Tester (/check/cam)
# Downloads portable EXE over HTTP to %TEMP%, runs -Wait, and deletes on exit.

$script:TeknisiDomain = "teknisi.local"
$script:CamExeName    = "<CAM_EXE_NAME>"

function Start-TeknisiCamTest {
    if ($script:CamExeName -eq "<CAM_EXE_NAME>" -or [string]::IsNullOrWhiteSpace($script:CamExeName)) {
        Write-Warning "Webcam executable not configured yet. Place your portable EXE in public/bin/ and set `$CamExeName in public/check/cam.ps1."
        return $false
    }

    $exe = Join-Path $env:TEMP $script:CamExeName
    try {
        Invoke-RestMethod -Uri "http://$($script:TeknisiDomain)/bin/$($script:CamExeName)" -OutFile $exe -ErrorAction Stop
        Start-Process -FilePath $exe -Wait
        return $true
    } finally {
        Remove-Item -Path $exe -Force -ErrorAction SilentlyContinue
    }
}

if (-not $global:TeknisiGuiMode) {
    $null = Start-TeknisiCamTest
}
