# 100% Full Layout Keyboard Matrix Tester (/check/kbd)
# Flat dark WPF tester highlighting pressed keys in solid #10B981.

function Start-TeknisiKbdTest {
    Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase

    $converter = New-Object System.Windows.Media.BrushConverter
    $bgBase      = $converter.ConvertFromString("#0B0D0E")
    $bgPanel     = $converter.ConvertFromString("#121A1B")
    $borderBrush = $converter.ConvertFromString("#1F2C2B")
    $accentBrush = $converter.ConvertFromString("#0A7B64")
    $passBrush   = $converter.ConvertFromString("#10B981")
    $textPrimary = $converter.ConvertFromString("#FFFFFF")
    $textMuted   = $converter.ConvertFromString("#6B7280")

    $win = New-Object System.Windows.Window
    $win.Title = "Teknisi Keyboard Matrix Tester (100%)"
    $win.Width = 1080
    $win.Height = 400
    $win.WindowStartupLocation = [System.Windows.WindowStartupLocation]::CenterScreen
    $win.Background = $bgBase
    $win.ResizeMode = [System.Windows.ResizeMode]::CanMinimize
    $win.FontFamily = New-Object System.Windows.Media.FontFamily("Segoe UI")

    $root = New-Object System.Windows.Controls.DockPanel
    $root.Margin = New-Object System.Windows.Thickness(14)

    # Top bar
    $topBar = New-Object System.Windows.Controls.DockPanel
    $topBar.Margin = New-Object System.Windows.Thickness(0, 0, 0, 10)
    [System.Windows.Controls.DockPanel]::SetDock($topBar, [System.Windows.Controls.Dock]::Top)

    $lblTitle = New-Object System.Windows.Controls.TextBlock
    $lblTitle.Text = "100% KEYBOARD MATRIX TESTER"
    $lblTitle.Foreground = $textPrimary
    $lblTitle.FontSize = 13
    $lblTitle.FontWeight = [System.Windows.FontWeights]::SemiBold
    $lblTitle.VerticalAlignment = [System.Windows.VerticalAlignment]::Center

    $lblCount = New-Object System.Windows.Controls.TextBlock
    $lblCount.Text = "Tested: 0 keys  •  ESC or Close to exit"
    $lblCount.Foreground = $textMuted
    $lblCount.FontSize = 11
    $lblCount.FontFamily = New-Object System.Windows.Media.FontFamily("Consolas")
    $lblCount.Margin = New-Object System.Windows.Thickness(14, 0, 0, 0)
    $lblCount.VerticalAlignment = [System.Windows.VerticalAlignment]::Center

    $btnReset = New-Object System.Windows.Controls.Button
    $btnReset.Content = "Reset"
    $btnReset.Background = $accentBrush
    $btnReset.Foreground = $textPrimary
    $btnReset.BorderThickness = New-Object System.Windows.Thickness(0)
    $btnReset.Padding = New-Object System.Windows.Thickness(12, 4, 12, 4)
    $btnReset.Cursor = [System.Windows.Input.Cursors]::Hand
    $btnReset.Focusable = $false
    [System.Windows.Controls.DockPanel]::SetDock($btnReset, [System.Windows.Controls.Dock]::Right)

    $null = $topBar.Children.Add($btnReset)
    $null = $topBar.Children.Add($lblTitle)
    $null = $topBar.Children.Add($lblCount)
    $null = $root.Children.Add($topBar)

    # 3-Column Matrix: Main | Nav+Arrows | Numpad
    $matrix = New-Object System.Windows.Controls.Grid
    foreach ($spacing in @(0, 12, 12)) {
        $col = New-Object System.Windows.Controls.ColumnDefinition
        $col.Width = [System.Windows.GridLength]::Auto
        $null = $matrix.ColumnDefinitions.Add($col)
    }

    $keyMap = @{}
    $tested = New-Object 'System.Collections.Generic.HashSet[string]'
    $unit = 38

    $newKey = {
        param([string]$id, [string]$label, [double]$wUnits = 1.0, [double]$hUnits = 1.0, [double]$rightGap = 3)
        $b = New-Object System.Windows.Controls.Border
        $b.Width = ($wUnits * $unit) + (($wUnits - 1) * 3)
        $b.Height = ($hUnits * $unit) + (($hUnits - 1) * 3)
        $b.Background = $bgPanel
        $b.BorderBrush = $borderBrush
        $b.BorderThickness = New-Object System.Windows.Thickness(1)
        $b.CornerRadius = New-Object System.Windows.CornerRadius(3)
        $b.Margin = New-Object System.Windows.Thickness(0, 0, $rightGap, 3)

        $t = New-Object System.Windows.Controls.TextBlock
        $t.Text = $label
        $t.Foreground = $textPrimary
        $t.FontSize = if ($label.Length -gt 3) { 9 } else { 11 }
        $t.FontFamily = New-Object System.Windows.Media.FontFamily("Consolas")
        $t.HorizontalAlignment = [System.Windows.HorizontalAlignment]::Center
        $t.VerticalAlignment = [System.Windows.VerticalAlignment]::Center
        $b.Child = $t

        if ($id) { $keyMap[$id] = $b }
        return $b
    }

    $addRow = {
        param($parent, $items)
        $sp = New-Object System.Windows.Controls.StackPanel
        $sp.Orientation = [System.Windows.Controls.Orientation]::Horizontal
        foreach ($item in $items) {
            if ($item.Spacer) {
                $gap = New-Object System.Windows.Controls.Border
                $gap.Width = $item.Spacer
                $null = $sp.Children.Add($gap)
            } else {
                $w = if ($item.W) { $item.W } else { 1.0 }
                $h = if ($item.H) { $item.H } else { 1.0 }
                $rg = if ($null -ne $item.G) { $item.G } else { 3 }
                $null = $sp.Children.Add((& $newKey $item.Id $item.L $w $h $rg))
            }
        }
        $null = $parent.Children.Add($sp)
    }

    # Column 0: Main Block
    $colMain = New-Object System.Windows.Controls.StackPanel
    [System.Windows.Controls.Grid]::SetColumn($colMain, 0)
    & $addRow $colMain @(
        @{Id="Escape";L="Esc"}, @{Spacer=22},
        @{Id="F1";L="F1"}, @{Id="F2";L="F2"}, @{Id="F3";L="F3"}, @{Id="F4";L="F4"}, @{Spacer=14},
        @{Id="F5";L="F5"}, @{Id="F6";L="F6"}, @{Id="F7";L="F7"}, @{Id="F8";L="F8"}, @{Spacer=14},
        @{Id="F9";L="F9"}, @{Id="F10";L="F10"}, @{Id="F11";L="F11"}, @{Id="F12";L="F12"}
    )
    & $addRow $colMain @(
        @{Id="Oem3";L="`~"}, @{Id="D1";L="1"}, @{Id="D2";L="2"}, @{Id="D3";L="3"}, @{Id="D4";L="4"},
        @{Id="D5";L="5"}, @{Id="D6";L="6"}, @{Id="D7";L="7"}, @{Id="D8";L="8"}, @{Id="D9";L="9"},
        @{Id="D0";L="0"}, @{Id="OemMinus";L="-"}, @{Id="OemPlus";L="="}, @{Id="Back";L="Bksp";W=2.0}
    )
    & $addRow $colMain @(
        @{Id="Tab";L="Tab";W=1.5}, @{Id="Q";L="Q"}, @{Id="W";L="W"}, @{Id="E";L="E"}, @{Id="R";L="R"},
        @{Id="T";L="T"}, @{Id="Y";L="Y"}, @{Id="U";L="U"}, @{Id="I";L="I"}, @{Id="O";L="O"},
        @{Id="P";L="P"}, @{Id="OemOpenBrackets";L="["}, @{Id="Oem6";L="]"}, @{Id="Oem5";L="\";W=1.5}
    )
    & $addRow $colMain @(
        @{Id="Capital";L="Caps";W=1.75}, @{Id="A";L="A"}, @{Id="S";L="S"}, @{Id="D";L="D"}, @{Id="F";L="F"},
        @{Id="G";L="G"}, @{Id="H";L="H"}, @{Id="J";L="J"}, @{Id="K";L="K"}, @{Id="L";L="L"},
        @{Id="Oem1";L=";"}, @{Id="OemQuotes";L="'"}, @{Id="Return";L="Enter";W=2.25}
    )
    & $addRow $colMain @(
        @{Id="LeftShift";L="LShift";W=2.25}, @{Id="Z";L="Z"}, @{Id="X";L="X"}, @{Id="C";L="C"}, @{Id="V";L="V"},
        @{Id="B";L="B"}, @{Id="N";L="N"}, @{Id="M";L="M"}, @{Id="OemComma";L=","}, @{Id="OemPeriod";L="."},
        @{Id="OemQuestion";L="/"}, @{Id="RightShift";L="RShift";W=2.75}
    )
    & $addRow $colMain @(
        @{Id="LeftCtrl";L="LCtrl";W=1.25}, @{Id="LWin";L="Win";W=1.25}, @{Id="LeftAlt";L="LAlt";W=1.25},
        @{Id="Space";L="Space";W=6.25},
        @{Id="RightAlt";L="RAlt";W=1.25}, @{Id="RWin";L="Fn/W";W=1.25}, @{Id="Apps";L="Menu";W=1.25}, @{Id="RightCtrl";L="RCtrl";W=1.25}
    )
    $null = $matrix.Children.Add($colMain)

    # Column 1: Nav & Arrows
    $colNav = New-Object System.Windows.Controls.StackPanel
    $colNav.Margin = New-Object System.Windows.Thickness(12, 0, 12, 0)
    [System.Windows.Controls.Grid]::SetColumn($colNav, 1)
    & $addRow $colNav @(@{Id="Snapshot";L="PrtSc"}, @{Id="Scroll";L="ScrLk"}, @{Id="Pause";L="Pause"})
    & $addRow $colNav @(@{Id="Insert";L="Ins"}, @{Id="Home";L="Home"}, @{Id="PageUp";L="PgUp"})
    & $addRow $colNav @(@{Id="Delete";L="Del"}, @{Id="End";L="End"}, @{Id="PageDown";L="PgDn"})
    $spacerRow = New-Object System.Windows.Controls.Border; $spacerRow.Height = $unit + 3; $null = $colNav.Children.Add($spacerRow)
    & $addRow $colNav @(@{Spacer=($unit + 3)}, @{Id="Up";L="▲"}, @{Spacer=($unit + 3)})
    & $addRow $colNav @(@{Id="Left";L="◀"}, @{Id="Down";L="▼"}, @{Id="Right";L="▶"})
    $null = $matrix.Children.Add($colNav)

    # Column 2: Numpad
    $colNum = New-Object System.Windows.Controls.StackPanel
    [System.Windows.Controls.Grid]::SetColumn($colNum, 2)
    $numTop = New-Object System.Windows.Controls.Border; $numTop.Height = $unit + 3; $null = $colNum.Children.Add($numTop)
    & $addRow $colNum @(@{Id="NumLock";L="Num"}, @{Id="Divide";L="/"}, @{Id="Multiply";L="*"}, @{Id="Subtract";L="-"})
    & $addRow $colNum @(@{Id="NumPad7";L="7"}, @{Id="NumPad8";L="8"}, @{Id="NumPad9";L="9"}, @{Id="Add";L="+"})
    & $addRow $colNum @(@{Id="NumPad4";L="4"}, @{Id="NumPad5";L="5"}, @{Id="NumPad6";L="6"}, @{Id="Clear";L="5/Clr"})
    & $addRow $colNum @(@{Id="NumPad1";L="1"}, @{Id="NumPad2";L="2"}, @{Id="NumPad3";L="3"}, @{Id="NumReturn";L="Ent"})
    & $addRow $colNum @(@{Id="NumPad0";L="0";W=2.0}, @{Id="Decimal";L="."}, @{Spacer=($unit + 3)})
    $null = $matrix.Children.Add($colNum)

    $null = $root.Children.Add($matrix)
    $win.Content = $root

    $btnReset.Add_Click({
        $tested.Clear()
        foreach ($b in $keyMap.Values) { $b.Background = $bgPanel }
        $lblCount.Text = "Tested: 0 keys  •  ESC or Close to exit"
    })

    $extProp = [System.Windows.Input.KeyEventArgs].GetProperty("IsExtendedKey", [System.Reflection.BindingFlags]"Instance,NonPublic")
    $win.Add_PreviewKeyDown({
        param($sender, $e)
        $key = if ($e.Key -eq [System.Windows.Input.Key]::System) { $e.SystemKey } else { $e.Key }
        $id = $key.ToString()
        if ($key -eq [System.Windows.Input.Key]::Return -and $extProp) {
            if ($extProp.GetValue($e, $null)) { $id = "NumReturn" }
        }
        if ($keyMap.ContainsKey($id)) {
            $keyMap[$id].Background = $passBrush
            $null = $tested.Add($id)
            $lblCount.Text = ("Tested: {0} / {1} keys" -f $tested.Count, $keyMap.Count)
        }
        $e.Handled = $true
    })

    $null = $win.ShowDialog()
}

if (-not $global:TeknisiGuiMode) {
    Start-TeknisiKbdTest
}
