# Teknisi Checkup Service — All-in-One WPF GUI (/checkup)
# Usage: irm http://teknisi.local/checkup | iex

$ErrorActionPreference = "Stop"
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase

$BaseUrl = "http://teknisi.local"
$global:TeknisiGuiMode = $true

# Load modular check scripts into memory
foreach ($mod in @("spec", "battery", "lcd", "kbd", "audio", "cam")) {
    $code = Invoke-RestMethod -Uri "$BaseUrl/check/$mod"
    Invoke-Expression $code
}

# Fetch and parse flat WPF MainWindow.xaml
[string]$xamlText = Invoke-RestMethod -Uri "$BaseUrl/ui/MainWindow.xaml"
$window = [System.Windows.Markup.XamlReader]::Parse($xamlText)

# Helper to resolve named XAML elements
function Get-UiElement {
    param([string]$Name)
    return $window.FindName($Name)
}

# Brushes for dynamic state updates
$bc = New-Object System.Windows.Media.BrushConverter
$brushAccent  = $bc.ConvertFromString("#0A7B64")
$brushTransp  = [System.Windows.Media.Brushes]::Transparent
$brushWhite   = $bc.ConvertFromString("#FFFFFF")
$brushTextSec = $bc.ConvertFromString("#D1D5DB")
$brushSuccess = $bc.ConvertFromString("#10B981")
$brushWarn    = $bc.ConvertFromString("#D97706")
$brushDanger  = $bc.ConvertFromString("#EF4444")

# Window chrome & title bar
(Get-UiElement "TxtHostLabel").Text = "— $env:COMPUTERNAME"
(Get-UiElement "TitleBar").Add_MouseLeftButtonDown({
    param($s, $e)
    if ($e.LeftButton -eq [System.Windows.Input.MouseButtonState]::Pressed) {
        $window.DragMove()
    }
})
(Get-UiElement "BtnMinimize").Add_Click({ $window.WindowState = [System.Windows.WindowState]::Minimized })
(Get-UiElement "BtnMaximize").Add_Click({
    if ($window.WindowState -eq [System.Windows.WindowState]::Maximized) {
        $window.WindowState = [System.Windows.WindowState]::Normal
    } else {
        $window.WindowState = [System.Windows.WindowState]::Maximized
    }
})
(Get-UiElement "BtnClose").Add_Click({ $window.Close() })

# Admin status check
$principal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
$isAdmin = $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
$txtAdmin = Get-UiElement "TxtAdminMode"
if ($isAdmin) {
    $txtAdmin.Text = "MODE: ADMIN"
    $txtAdmin.Foreground = $brushSuccess
} else {
    $txtAdmin.Text = "MODE: STANDARD"
    $txtAdmin.Foreground = $brushWarn
}

# Sidebar navigation
$navMap = @(
    @{ Nav = (Get-UiElement "NavSpec");    Panel = (Get-UiElement "PanelSpec") },
    @{ Nav = (Get-UiElement "NavBattery"); Panel = (Get-UiElement "PanelBattery") },
    @{ Nav = (Get-UiElement "NavLcd");     Panel = (Get-UiElement "PanelLcd") },
    @{ Nav = (Get-UiElement "NavKbd");     Panel = (Get-UiElement "PanelKbd") },
    @{ Nav = (Get-UiElement "NavAudio");   Panel = (Get-UiElement "PanelAudio") },
    @{ Nav = (Get-UiElement "NavCam");     Panel = (Get-UiElement "PanelCam") }
)

function Set-ActivePanel {
    param($ActiveNav)
    foreach ($entry in $navMap) {
        $isMatch = ($entry.Nav.Name -eq $ActiveNav.Name)
        if ($isMatch) {
            $entry.Nav.Background = $brushAccent
            $entry.Nav.Foreground = $brushWhite
            $entry.Panel.Visibility = [System.Windows.Visibility]::Visible
        } else {
            $entry.Nav.Background = $brushTransp
            $entry.Nav.Foreground = $brushTextSec
            $entry.Panel.Visibility = [System.Windows.Visibility]::Collapsed
        }
    }
}

foreach ($entry in $navMap) {
    $btn = $entry.Nav
    $btn.Add_Click({
        param($sender, $e)
        Set-ActivePanel -ActiveNav $sender
    })
}

# 1. System & Spec loader
function Update-SpecPanel {
    $spec = Get-TeknisiSpec
    (Get-UiElement "TxtCpuName").Text         = $spec.CpuName
    (Get-UiElement "TxtCpuDetail").Text       = $spec.CpuDetail
    (Get-UiElement "TxtRamTotal").Text        = $spec.RamTotal
    (Get-UiElement "TxtRamDetail").Text       = $spec.RamDetail
    (Get-UiElement "TxtDiskModel").Text       = $spec.DiskModel
    (Get-UiElement "TxtDiskHealth").Text      = $spec.DiskHealth
    (Get-UiElement "TxtModel").Text           = $spec.Model
    (Get-UiElement "TxtSerial").Text          = $spec.Serial
    (Get-UiElement "TxtWlanState").Text       = $spec.WlanState
    (Get-UiElement "TxtWlanAdapter").Text     = $spec.WlanAdapter
    (Get-UiElement "TxtWlanDetail").Text      = $spec.WlanDetail
    (Get-UiElement "TxtBitLockerBadge").Text  = $spec.BitLockerBadge
    (Get-UiElement "TxtBitLockerStatus").Text = $spec.BitLockerStatus
    (Get-UiElement "TxtBitLockerDetail").Text = $spec.BitLockerDetail

    $blBadge = Get-UiElement "TxtBitLockerBadge"
    if ($spec.BitLockerBadge -eq "OFF") {
        $blBadge.Foreground = $brushSuccess
    } elseif ($spec.BitLockerBadge -eq "ON") {
        $blBadge.Foreground = $brushWarn
    } else {
        $blBadge.Foreground = $brushDanger
    }
}
(Get-UiElement "BtnRefreshSpec").Add_Click({ Update-SpecPanel })

# 2. Battery Health loader
function Update-BatteryPanel {
    $bat = Get-TeknisiBattery
    (Get-UiElement "TxtBatDesign").Text = $bat.DesignCapacity
    (Get-UiElement "TxtBatFull").Text   = $bat.FullCharge
    (Get-UiElement "TxtBatCycles").Text = $bat.CycleCount

    $txtPct = Get-UiElement "TxtBatHealthPct"
    $bar    = Get-UiElement "BarBatHealth"
    $txtWear = Get-UiElement "TxtBatWear"

    if ($bat.Available) {
        $txtPct.Text = "$($bat.HealthPct)%"
        $bar.Value = $bat.HealthPct
        $txtWear.Text = "Wear Level: $($bat.WearPct)%"
        $txtPct.Foreground = if ($bat.HealthPct -ge 80) { $brushSuccess } elseif ($bat.HealthPct -ge 60) { $brushWarn } else { $brushDanger }
    } else {
        $txtPct.Text = "N/A"
        $bar.Value = 0
        $txtWear.Text = $bat.Message
        $txtPct.Foreground = $brushWarn
    }
}
(Get-UiElement "BtnRefreshBattery").Add_Click({ Update-BatteryPanel })
(Get-UiElement "NavBattery").Add_Click({ Update-BatteryPanel })

# 3. LCD Test launcher
(Get-UiElement "BtnLaunchLcd").Add_Click({ Start-TeknisiLcdTest })

# 4. Keyboard 100% Matrix launcher
(Get-UiElement "BtnLaunchKbd").Add_Click({ Start-TeknisiKbdTest })

# 5. Audio & Mic
(Get-UiElement "BtnTestLeft").Add_Click({ Invoke-TeknisiStereoTone -Channel Left })
(Get-UiElement "BtnTestRight").Add_Click({ Invoke-TeknisiStereoTone -Channel Right })
(Get-UiElement "NavAudio").Add_Click({
    $mic = Get-TeknisiMicStatus
    $el = Get-UiElement "TxtMicStatus"
    $el.Text = $mic.Text
    $el.Foreground = if ($mic.Available) { $brushSuccess } else { $brushDanger }
})

# 6. Webcam Tester launcher
(Get-UiElement "BtnLaunchCam").Add_Click({
    $ok = Start-TeknisiCamTest
    if (-not $ok) {
        [System.Windows.MessageBox]::Show(
            "Webcam executable is not configured yet.`nPlace your portable .exe in public/bin/ and set `$CamExeName in public/check/cam.ps1.",
            "Teknisi Checkup — Webcam",
            [System.Windows.MessageBoxButton]::OK,
            [System.Windows.MessageBoxImage]::Information
        ) | Out-Null
    }
})

# Initial population
Update-SpecPanel
$null = $window.ShowDialog()
$global:TeknisiGuiMode = $false
