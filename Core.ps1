$ErrorActionPreference = 'Stop'
$script:Root = Join-Path $env:LOCALAPPDATA '10074Pack'
$script:Assets = Join-Path $script:Root 'Assets'
$script:Backup = Join-Path $script:Root 'backup.json'
$script:Log = { param($s) Write-Host $s }
function Say($s) { & $script:Log $s }
function Ensure-Root { New-Item -ItemType Directory -Path $script:Root -Force | Out-Null }
function Find-7Zip {
    $c = Get-Command 7z.exe -ErrorAction SilentlyContinue
    if ($c) { return $c.Source }
    foreach ($base in @($env:ProgramFiles, [Environment]::GetEnvironmentVariable('ProgramFiles(x86)'))) {
        if ($base) { $p = Join-Path $base '7-Zip\7z.exe'; if (Test-Path $p) { return $p } }
    }
    throw 'Install 7-Zip from https://www.7-zip.org/ first.'
}
function Invoke-7Zip($Exe, [string[]]$Arguments) {
    $output = & $Exe @Arguments 2>&1
    if ($LASTEXITCODE -ne 0) { throw "7-Zip failed ($LASTEXITCODE): $($output | Select-Object -Last 8 | Out-String)" }
    return $output
}
function Import-Donor([string]$Iso) {
    Ensure-Root
    if (Test-Path $script:Backup) { throw 'Restore the active profile before importing another donor.' }
    if (!(Test-Path -LiteralPath $Iso -PathType Leaf) -or [IO.Path]::GetExtension($Iso) -ne '.iso') { throw 'Select a local ISO file.' }
    $exe = Find-7Zip
    $temp = Join-Path $script:Root ('import-' + [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $temp | Out-Null
    try {
        Say 'Extracting installation image; this may take several minutes.'
        Invoke-7Zip $exe @('x','-y',"-o$temp",'--',$Iso,'sources\install.wim','sources\install.esd') | Out-Null
        $images = @(Get-ChildItem -LiteralPath $temp -Recurse -File | Where-Object { $_.Name -in @('install.wim','install.esd') })
        if ($images.Count -ne 1) { throw 'Expected one install.wim or install.esd. Split WIM is not supported.' }
        $image = $images[0].FullName
        $listing = Invoke-7Zip $exe @('l','-slt','--',$image)
        $paths = @($listing | ForEach-Object { if ($_ -match '^Path = (.+)$') { $Matches[1] } })
        $kernel = $paths | Where-Object { $_ -match '^(?:\d+\\)?Windows\\System32\\ntoskrnl\.exe$' } | Select-Object -First 1
        if (!$kernel) { throw 'Unable to locate an installation image kernel.' }
        $prefix = $kernel.Substring(0,$kernel.Length - 'Windows\System32\ntoskrnl.exe'.Length)
        $stage = Join-Path $temp 'donor'
        Invoke-7Zip $exe @('x','-y',"-o$stage",'--',$image,$kernel) | Out-Null
        $version = (Get-Item -LiteralPath (Join-Path $stage $kernel)).VersionInfo
        if ($version.FileBuildPart -ne 10074) { throw "Donor kernel build is $($version.FileBuildPart), not 10074." }
        Say 'Verified build 10074. Importing wallpapers, sounds and cursors.'
        $patterns = @($prefix+'Windows\Web\*'; $prefix+'Windows\Media\*'; $prefix+'Windows\Cursors\*')
        Invoke-7Zip $exe (@('x','-y',"-o$stage",'-r','--',$image) + $patterns) | Out-Null
        $windows = Join-Path $stage ($prefix+'Windows')
        $new = Join-Path $temp 'assets'
        New-Item -ItemType Directory -Path $new | Out-Null
        foreach ($name in @('Web','Media','Cursors')) {
            $source = Join-Path $windows $name
            if (Test-Path $source) { Copy-Item -LiteralPath $source -Destination $new -Recurse }
        }
        if (!(Get-ChildItem -LiteralPath $new -Recurse -File -Filter '*.jpg' | Select-Object -First 1)) { throw 'No donor wallpaper extracted.' }
        $old = Join-Path $script:Root 'Assets.previous'
        if (Test-Path $old) { Remove-Item -LiteralPath $old -Recurse -Force }
        if (Test-Path $script:Assets) { Move-Item -LiteralPath $script:Assets -Destination $old }
        try { Move-Item -LiteralPath $new -Destination $script:Assets } catch {
            if (Test-Path $old) { Move-Item -LiteralPath $old -Destination $script:Assets }; throw
        }
        if (Test-Path $old) { Remove-Item -LiteralPath $old -Recurse -Force }
        Say 'Donor import complete.'
    } finally { Remove-Item -LiteralPath $temp -Recurse -Force -ErrorAction SilentlyContinue }
}
function Initialize-Native {
    if (!('PackNative' -as [type])) {
        Add-Type -TypeDefinition @'
using System;
using System.Text;
using System.Runtime.InteropServices;
public static class PackNative {
 [DllImport("user32.dll", CharSet=CharSet.Unicode, SetLastError=true)]
 public static extern bool SystemParametersInfo(uint action,uint param,string value,uint flags);
 [DllImport("user32.dll", CharSet=CharSet.Unicode, SetLastError=true)]
 public static extern bool SystemParametersInfo(uint action,uint param,StringBuilder value,uint flags);
 [DllImport("user32.dll", SetLastError=true)]
 public static extern bool SystemParametersInfo(uint action,uint param,IntPtr value,uint flags);
}
'@
    }
}
function Get-Wallpaper {
    Initialize-Native
    $b = New-Object System.Text.StringBuilder 32768
    if (![PackNative]::SystemParametersInfo(0x73,32768,$b,0)) { throw 'Cannot read current wallpaper.' }
    $b.ToString()
}
function Set-Wallpaper([string]$Path) {
    Initialize-Native
    if (![PackNative]::SystemParametersInfo(20,0,$Path,3)) { throw 'Cannot set wallpaper.' }
}
function Get-Profile {
    $adv = 'Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'
    $theme = 'Software\Microsoft\Windows\CurrentVersion\Themes\Personalize'
    $list = @(
        @{Key=$adv;Name='TaskbarAl';Value=0;Kind='DWord'},
        @{Key=$adv;Name='TaskbarDa';Value=0;Kind='DWord'},
        @{Key='Software\Microsoft\Windows\CurrentVersion\Search';Name='SearchboxTaskbarMode';Value=2;Kind='DWord'},
        @{Key=$theme;Name='AppsUseLightTheme';Value=1;Kind='DWord'},
        @{Key=$theme;Name='SystemUsesLightTheme';Value=0;Kind='DWord'},
        @{Key=$theme;Name='EnableTransparency';Value=1;Kind='DWord'}
    )
    $cursorMap = @{Arrow='aero_arrow.cur';Help='aero_helpsel.cur';AppStarting='aero_working.ani';Wait='aero_busy.ani';Hand='aero_link.cur';Crosshair='aero_cross.cur';IBeam='aero_text.cur';No='aero_unavail.cur';SizeNS='aero_ns.cur';SizeWE='aero_ew.cur';SizeNWSE='aero_nwse.cur';SizeNESW='aero_nesw.cur';SizeAll='aero_move.cur';UpArrow='aero_up.cur'}
    foreach ($name in $cursorMap.Keys) {
        $p = Join-Path $script:Assets ('Cursors\'+$cursorMap[$name])
        if (Test-Path $p) { $list += @{Key='Control Panel\Cursors';Name=$name;Value=$p;Kind='String'} }
    }
    $events = @{SystemAsterisk='Windows Background.wav';SystemExclamation='Windows Exclamation.wav';SystemHand='Windows Critical Stop.wav';SystemNotification='Windows Notify System Generic.wav';SystemQuestion='Windows Ding.wav';MailBeep='Windows Notify Email.wav';DeviceConnect='Windows Hardware Insert.wav';DeviceDisconnect='Windows Hardware Remove.wav';DeviceFail='Windows Hardware Fail.wav'}
    foreach ($name in $events.Keys) {
        $p = Join-Path $script:Assets ('Media\'+$events[$name])
        $key = 'AppEvents\Schemes\Apps\.Default\'+$name+'\.Current'
        if ((Test-Path $p) -and (Test-Path ('HKCU:\'+$key))) { $list += @{Key=$key;Name='';Value=$p;Kind='String'} }
    }
    $list
}
function Read-Entry($entry) {
    $key = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey($entry.Key)
    try {
        $exists = $null -ne $key -and $key.GetValueNames() -contains $entry.Name
        $kind = $null; $value = $null
        if ($exists) {
            $kind = $key.GetValueKind($entry.Name).ToString()
            $value = $key.GetValue($entry.Name,$null,[Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames)
            if ($kind -notin @('String','ExpandString','DWord','QWord','Binary','MultiString')) { throw "Unsupported registry type: $kind" }
        }
        @{Key=$entry.Key;Name=$entry.Name;Exists=$exists;Kind=$kind;Value=$value}
    } finally { if ($key) { $key.Dispose() } }
}
function Write-Entry($entry) {
    $key = [Microsoft.Win32.Registry]::CurrentUser.CreateSubKey($entry.Key)
    try {
        $v = switch ($entry.Kind) {
            'DWord' { [int]$entry.Value }
            'QWord' { [long]$entry.Value }
            'Binary' { ,([byte[]]$entry.Value) }
            'MultiString' { ,([string[]]$entry.Value) }
            default { [string]$entry.Value }
        }
        $key.SetValue($entry.Name,$v,[Microsoft.Win32.RegistryValueKind]$entry.Kind)
    } finally { $key.Dispose() }
}
function Refresh-Cursors {
    Initialize-Native
    if (![PackNative]::SystemParametersInfo(0x57,0,[IntPtr]::Zero,0)) { Say 'Cursor refresh failed; sign out and back in.' }
}
function Restore-Profile {
    if (!(Test-Path $script:Backup)) { throw 'No active profile backup.' }
    $state = Get-Content -LiteralPath $script:Backup -Raw | ConvertFrom-Json
    foreach ($entry in $state.Entries) {
        if ($entry.Exists) { Write-Entry $entry } else {
            $key = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey($entry.Key,$true)
            if ($key) { try { $key.DeleteValue($entry.Name,$false) } finally { $key.Dispose() } }
        }
    }
    $wall = [string]$state.Wallpaper
    if ($wall -and !(Test-Path -LiteralPath $wall)) { $wall = [string]$state.WallpaperCopy }
    if ($wall -and !(Test-Path -LiteralPath $wall)) { throw 'Original wallpaper unavailable; backup retained.' }
    Set-Wallpaper $wall
    Refresh-Cursors
    Remove-Item -LiteralPath $script:Backup -Force
    Say 'Original registry values and wallpaper restored. Sign out and back in.'
}
function Apply-Profile {
    Ensure-Root
    if ([Environment]::OSVersion.Version.Build -lt 22000) { throw 'Windows 11 is required.' }
    if (Test-Path $script:Backup) { throw 'Profile already active. Restore it first.' }
    $wall = Get-ChildItem -LiteralPath $script:Assets -Recurse -File -Filter 'img0.jpg' -ErrorAction SilentlyContinue | Select-Object -First 1
    if (!$wall) { throw 'Import a donor containing img0.jpg first.' }
    $entries = @(Get-Profile)
    $original = Get-Wallpaper
    $copy = ''
    if ($original -and (Test-Path -LiteralPath $original -PathType Leaf)) {
        $copy = Join-Path $script:Root ('original-wallpaper'+[IO.Path]::GetExtension($original))
        Copy-Item -LiteralPath $original -Destination $copy -Force
    }
    $state = @{Schema=1;Wallpaper=$original;WallpaperCopy=$copy;Entries=@($entries | ForEach-Object { Read-Entry $_ })}
    $tmp = $script:Backup+'.tmp'
    $state | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath $tmp -Encoding UTF8
    Move-Item -LiteralPath $tmp -Destination $script:Backup
    try {
        foreach ($entry in $entries) { Write-Entry $entry }
        Set-Wallpaper $wall.FullName
        Refresh-Cursors
        Say 'Profile applied. Sign out and back in to refresh Explorer.'
    } catch {
        $failure = $_
        try { Restore-Profile } catch { Say "Automatic rollback failed; backup retained: $_" }
        throw $failure
    }
}
