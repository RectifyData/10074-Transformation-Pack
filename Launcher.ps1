Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[Windows.Forms.Application]::EnableVisualStyles()
$f=New-Object Windows.Forms.Form
$f.Text='Start | 10074-inspired'
$f.FormBorderStyle='SizableToolWindow'
$f.StartPosition='Manual'
$f.Size=New-Object Drawing.Size(580,510)
$f.MinimumSize=$f.Size
$f.BackColor=[Drawing.Color]::FromArgb(35,35,35)
$f.ForeColor=[Drawing.Color]::White
$f.Font=New-Object Drawing.Font('Segoe UI',11)
$f.TopMost=$true
$area=[Windows.Forms.Screen]::PrimaryScreen.WorkingArea
$f.Location=New-Object Drawing.Point($area.Left,($area.Bottom-$f.Height))
$h=New-Object Windows.Forms.Label
$h.Text='Start'
$h.Font=New-Object Drawing.Font('Segoe UI Light',25)
$h.SetBounds(18,12,420,54)
$f.Controls.Add($h)
$pin=New-Object Windows.Forms.CheckBox
$pin.Text='Always on top'; $pin.Checked=$true
$pin.SetBounds(425,25,140,30)
$pin.Add_CheckedChanged({$f.TopMost=$pin.Checked})
$f.Controls.Add($pin)
$tiles=@(
 @{Text='File Explorer';Target='explorer.exe';Color='#0078D7'},
 @{Text='Settings';Target='ms-settings:';Color='#0063B1'},
 @{Text='Calculator';Target='calc.exe';Color='#107C10'},
 @{Text='Notepad';Target='notepad.exe';Color='#0078D7'},
 @{Text='Photos';Target='ms-photos:';Color='#881798'},
 @{Text='Windows Security';Target='windowsdefender:';Color='#0063B1'},
 @{Text='Run';Target='run';Color='#404040'},
 @{Text='Personalization';Target='ms-settings:personalization';Color='#0078D7'},
 @{Text='Pack setup';Target='setup';Color='#107C10'}
)
for($i=0;$i -lt $tiles.Count;$i++){
 $tile=$tiles[$i]
 $b=New-Object Windows.Forms.Button
 $b.Text=$tile.Text; $b.Tag=$tile.Target
 $b.FlatStyle='Flat'; $b.FlatAppearance.BorderSize=0
 $b.BackColor=[Drawing.ColorTranslator]::FromHtml($tile.Color)
 $b.ForeColor=[Drawing.Color]::White
 $b.TextAlign='BottomLeft'
 $b.SetBounds((18+($i%3)*180),(78+[int][Math]::Floor($i/3)*120),170,110)
 $b.Add_Click({
   param($sender,$e)
   try {
     switch ($sender.Tag) {
       'run' { (New-Object -ComObject Shell.Application).FileRun() }
       'setup' { Start-Process (Join-Path $PSScriptRoot 'Setup.cmd') }
       default { Start-Process $sender.Tag }
     }
   } catch { [Windows.Forms.MessageBox]::Show([string]$_,'Launcher') | Out-Null }
 })
 $f.Controls.Add($b)
}
[void]$f.ShowDialog()
