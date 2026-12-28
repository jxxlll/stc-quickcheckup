# LCD Dead Pixel & Backlight Bleed Test (/check/lcd)
# Pure WPF fullscreen borderless TopMost solid color cycler.

function Start-TeknisiLcdTest {
    Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase

    $colors = @(
        @{ Name = "Black"; Hex = "#000000" },
        @{ Name = "White"; Hex = "#FFFFFF" },
        @{ Name = "Red";   Hex = "#FF0000" },
        @{ Name = "Lime";  Hex = "#00FF00" },
        @{ Name = "Blue";  Hex = "#0000FF" },
        @{ Name = "Gray";  Hex = "#808080" }
    )

    $win = New-Object System.Windows.Window
    $win.Title = "LCD Dead Pixel Test"
    $win.WindowStyle = [System.Windows.WindowStyle]::None
    $win.WindowState = [System.Windows.WindowState]::Maximized
    $win.Topmost = $true
    $win.Cursor = [System.Windows.Input.Cursors]::None

    $converter = New-Object System.Windows.Media.BrushConverter
    $state = @{ Index = 0 }
    $win.Background = $converter.ConvertFromString($colors[0].Hex)

    $advance = {
        param($delta)
        $state.Index = ($state.Index + $delta + $colors.Count) % $colors.Count
        $win.Background = $converter.ConvertFromString($colors[$state.Index].Hex)
    }

    $win.Add_MouseLeftButtonDown({ & $advance 1 })
    $win.Add_KeyDown({
        param($sender, $e)
        switch ($e.Key) {
            "Escape" { $win.Close() }
            "Space"  { & $advance 1 }
            "Right"  { & $advance 1 }
            "Left"   { & $advance -1 }
        }
    })

    $null = $win.ShowDialog()
}

if (-not $global:TeknisiGuiMode) {
    Start-TeknisiLcdTest
}
