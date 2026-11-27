Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
. (Join-Path $PSScriptRoot 'Core.ps1')
[Windows.Forms.Application]::EnableVisualStyles()
$form = New-Object Windows.Forms.Form
$form.Text = '10074 Transformation Pack | Preview'
$form.Size = New-Object Drawing.Size(690,510)
$form.MinimumSize = $form.Size
$form.StartPosition = 'CenterScreen'
$form.BackColor = [Drawing.Color]::FromArgb(245,245,245)
$form.Font = New-Object Drawing.Font('Segoe UI',10)
$head = New-Object Windows.Forms.Label
$head.Text = 'Windows 10 | 10074'
$head.Font = New-Object Drawing.Font('Segoe UI Light',25)
$head.SetBounds(20,15,630,55)
$form.Controls.Add($head)
$info = New-Object Windows.Forms.Label
$info.Text = 'Import your original ISO, apply the visual profile, or restore Windows 11.'
$info.SetBounds(22,78,630,44)
$form.Controls.Add($info)
$path = New-Object Windows.Forms.TextBox
$path.SetBounds(22,130,510,29)
$path.ReadOnly = $true
$form.Controls.Add($path)
$browse = New-Object Windows.Forms.Button
$browse.Text='Browse ISO'
$browse.SetBounds(540,128,115,32)
$form.Controls.Add($browse)
$log = New-Object Windows.Forms.TextBox
$log.Multiline=$true; $log.ReadOnly=$true; $log.ScrollBars='Vertical'
$log.SetBounds(22,225,633,175)
$log.Anchor='Top,Bottom,Left,Right'
$form.Controls.Add($log)
$progress = New-Object Windows.Forms.ProgressBar
$progress.SetBounds(22,410,633,18)
$progress.Anchor='Bottom,Left,Right'
$form.Controls.Add($progress)
$buttons=@()
function Add-Button($title,$x,$width) {
    $b=New-Object Windows.Forms.Button
    $b.Text=$title; $b.SetBounds($x,177,$width,35)
    $form.Controls.Add($b)
    $b
}
$import=Add-Button 'Import ISO' 22 142
$apply=Add-Button 'Apply profile' 172 150
$restore=Add-Button 'Restore' 330 145
$launcher=Add-Button 'Floating menu' 483 172
$buttons=@($browse,$import,$apply,$restore,$launcher)
$script:Log = { param($s) $log.AppendText(([string]$s)+[Environment]::NewLine); $log.Refresh() }
$script:Busy=$false
function Run-Task([scriptblock]$work) {
    if ($script:Busy) { return }
    $script:Busy=$true
    foreach ($b in $buttons) { $b.Enabled=$false }
    $progress.Style='Marquee'; $progress.MarqueeAnimationSpeed=30
    $form.UseWaitCursor=$true
    try { $form.Refresh(); & $work } catch {
        Say "ERROR: $_"
        [Windows.Forms.MessageBox]::Show($form,[string]$_,'Operation failed','OK','Error') | Out-Null
    } finally {
        $progress.Style='Blocks'; $progress.Value=0
        $form.UseWaitCursor=$false
        foreach ($b in $buttons) { $b.Enabled=$true }
        $script:Busy=$false
    }
}
$browse.Add_Click({
    $d=New-Object Windows.Forms.OpenFileDialog
    $d.Filter='Windows ISO (*.iso)|*.iso'
    try { if ($d.ShowDialog($form) -eq 'OK') { $path.Text=$d.FileName } } finally { $d.Dispose() }
})
$import.Add_Click({ Run-Task { Import-Donor $path.Text } })
$apply.Add_Click({ Run-Task { Apply-Profile } })
$restore.Add_Click({ Run-Task { Restore-Profile } })
$launcher.Add_Click({ Start-Process -FilePath (Join-Path $PSScriptRoot 'Launcher.cmd') })
$form.Add_FormClosing({ param($sender,$e) if ($script:Busy) { $e.Cancel=$true } })
Say 'Ready. No system files will be replaced.'
if (Test-Path $script:Backup) { Say 'An active profile backup exists.' }
[void]$form.ShowDialog()
