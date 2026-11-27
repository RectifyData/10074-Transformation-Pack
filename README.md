# 10074 Transformation Pack

A reversible **Windows 11 visual preview** inspired by Windows 10 Insider Preview build 10074 (April 2015). Bring your own lawfully obtained 10074 ISO. No Microsoft binaries or assets are redistributed.

## Install
1. Download and extract the release ZIP (or the source ZIP).
2. Install [7-Zip](https://www.7-zip.org/) if you want to import an ISO.
3. Double-click **Setup.cmd**. Select the ISO, import its assets, and apply the profile.
4. Sign out and back in if Explorer does not refresh. Use **Restore** in Setup to undo changes.

No administrator elevation is requested. Use the same Windows account for apply and restore. Test in a VM first. Windows 11 x64 is the initial target; builds 26100 and later are intended, not yet live-tested.

## What is implemented
- Visible WinForms installer with status and error logs.
- Donor ISO import using 7-Zip, verifying the extracted kernel reports build 10074 before importing wallpapers, sounds and cursors.
- Per-user reversible wallpaper, light/dark colors, left taskbar alignment, search box, widgets setting, cursor and sound changes.
- Optional floating 2015-inspired launcher with static tiles and shortcuts. It does not replace the native Start menu or intercept the Windows key.
- Registry value backup with original types and existence, plus wallpaper backup and transaction rollback on failure.

## Not a 1:1 shell yet
Windows 11 may ignore some taskbar settings depending on the build. Native Start, Action Center, Explorer ribbon, lock screen, glass and window geometry are not replaced. Live tiles are not implemented. For deeper styling, see [Windhawk](https://windhawk.net/) and [ExplorerPatcher](https://github.com/valinet/ExplorerPatcher) (optional, separately installed; do not combine competing shell mods). This pack never replaces system DLLs, bypasses signing or modifies the boot chain.

## Uninstall
Open Setup and select Restore. Backup and donor files are stored under `%LOCALAPPDATA%\10074Pack`. Keep this folder until restore succeeds. Close the floating launcher separately. No services are installed.

## Validation
The release workflow parses all PowerShell files and runs non-destructive tests. A VM test with a genuine build 10074 ISO and a Windows 11 desktop is still required. This is a preview, not a verified exact recreation.
