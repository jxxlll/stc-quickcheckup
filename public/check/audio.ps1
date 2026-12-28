# Stereo Speaker (L/R) & Microphone Check (/check/audio)
# Generates pure PCM stereo WAV tones in memory (zero external files).

function Invoke-TeknisiStereoTone {
    param(
        [ValidateSet("Left", "Right")]
        [string]$Channel = "Left"
    )

    $sampleRate = 44100
    $durationSec = 0.75
    $freq = if ($Channel -eq "Left") { 440.0 } else { 523.25 }
    $numSamples = [int]($sampleRate * $durationSec)
    $dataBytes = $numSamples * 4  # 16-bit stereo = 4 bytes per frame

    $ms = New-Object System.IO.MemoryStream
    $bw = New-Object System.IO.BinaryWriter($ms)

    # RIFF WAV Header
    $bw.Write([System.Text.Encoding]::ASCII.GetBytes("RIFF"))
    $bw.Write([int](36 + $dataBytes))
    $bw.Write([System.Text.Encoding]::ASCII.GetBytes("WAVE"))
    $bw.Write([System.Text.Encoding]::ASCII.GetBytes("fmt "))
    $bw.Write([int]16)          # PCM chunk size
    $bw.Write([int16]1)         # PCM format
    $bw.Write([int16]2)         # Stereo (2 channels)
    $bw.Write([int]$sampleRate)
    $bw.Write([int]($sampleRate * 4))
    $bw.Write([int16]4)         # Block align
    $bw.Write([int16]16)        # Bits per sample
    $bw.Write([System.Text.Encoding]::ASCII.GetBytes("data"))
    $bw.Write([int]$dataBytes)

    $amp = 14000
    for ($i = 0; $i -lt $numSamples; $i++) {
        $sample = [int16]([math]::Sin(2.0 * [math]::PI * $freq * $i / $sampleRate) * $amp)
        if ($Channel -eq "Left") {
            $bw.Write($sample)
            $bw.Write([int16]0)
        } else {
            $bw.Write([int16]0)
            $bw.Write($sample)
        }
    }
    $bw.Flush()
    $ms.Position = 0

    $player = New-Object System.Media.SoundPlayer($ms)
    $player.PlaySync()
    $player.Dispose()
    $bw.Dispose()
    $ms.Dispose()
}

function Get-TeknisiMicStatus {
    $capPath = "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\MMDevices\Audio\Capture"
    $activeCount = 0
    if (Test-Path $capPath) {
        $activeCount = @(Get-ChildItem $capPath -ErrorAction SilentlyContinue | Where-Object {
            (Get-ItemProperty $_.PSPath -Name "DeviceState" -ErrorAction SilentlyContinue).DeviceState -eq 1
        }).Count
    }

    $audioDevs = @(Get-CimInstance -ClassName Win32_SoundDevice -ErrorAction SilentlyContinue | Where-Object { $_.Status -eq 'OK' })
    if ($activeCount -gt 0) {
        return [PSCustomObject]@{
            Available = $true
            Text      = "Ready — $activeCount Active Capture Device(s)"
        }
    } elseif ($audioDevs.Count -gt 0) {
        return [PSCustomObject]@{
            Available = $true
            Text      = "Audio Hardware OK ($($audioDevs[0].Name))"
        }
    } else {
        return [PSCustomObject]@{
            Available = $false
            Text      = "No active microphone/capture device detected"
        }
    }
}

if (-not $global:TeknisiGuiMode) {
    Write-Host "`n=== TEKNISI CHECKUP: AUDIO & MIC CHECK ===" -ForegroundColor Cyan
    $mic = Get-TeknisiMicStatus
    Write-Host ("Microphone : {0}" -f $mic.Text)
    Write-Host "Playing LEFT channel tone (440 Hz)..." -ForegroundColor Green
    Invoke-TeknisiStereoTone -Channel Left
    Start-Sleep -Milliseconds 250
    Write-Host "Playing RIGHT channel tone (523 Hz)..." -ForegroundColor Green
    Invoke-TeknisiStereoTone -Channel Right
    Write-Host "Audio test complete.`n"
}
