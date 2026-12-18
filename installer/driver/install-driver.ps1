# X52 Pro: the screen and lights driver (libusb-win32 1.4.0.2, x64) for the X52, step by step.
#
# What it does, in this order, and it stops at the first thing that fails:
#   1. Asks Windows for administrator rights (the driver goes into Windows's own folders).
#   2. Copies libusb0.sys to System32\drivers and libusb0.dll to System32, and checks the copies.
#   3. Adds libusb-win32 as a filter on the X52 only, never on a whole class of devices.
#   4. Checks that Windows still has the stick working. If it does not, the filter is taken off again.
# It changes nothing else. Run with -Remove to take the filter off the X52 again (the driver files stay, other
# programs may use them). The log is install-driver.log beside this file.
param([switch]$Remove, [switch]$Pause)

$ErrorActionPreference = 'Stop'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$log  = Join-Path $here 'install-driver.log'

function Test-Admin {
    $id = [Security.Principal.WindowsIdentity]::GetCurrent()
    (New-Object Security.Principal.WindowsPrincipal $id).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

if (-not (Test-Admin)) {
    $args2 = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', ('"' + $MyInvocation.MyCommand.Path + '"'))
    if ($Remove) { $args2 += '-Remove' }
    if ($Pause)  { $args2 += '-Pause' }
    try {
        Start-Process -FilePath (Join-Path $env:windir 'System32\WindowsPowerShell\v1.0\powershell.exe') `
            -ArgumentList $args2 -Verb RunAs -Wait
    } catch {
        Write-Host 'Administrator rights were not given, so nothing was changed.'
        if ($Pause) { Read-Host 'Press Enter to close' | Out-Null }
    }
    exit
}

$lines = New-Object System.Collections.Generic.List[string]
function Say([string]$text) { Write-Host $text; $lines.Add(('{0:yyyy-MM-dd HH:mm:ss}  {1}' -f (Get-Date), $text)) }
function Finish([int]$code) {
    $lines | Add-Content -Path $log -Encoding UTF8
    if ($Pause) { Read-Host 'Press Enter to close' | Out-Null }
    exit $code
}

$sys = Join-Path $env:windir 'System32\drivers\libusb0.sys'
$dll = Join-Path $env:windir 'System32\libusb0.dll'
$tool = Join-Path $here 'install-filter.exe'

# The X52's own USB devices that are plugged in now, as the hardware ids the filter tool asks for.
function Get-Sticks {
    Get-PnpDevice -PresentOnly -ErrorAction SilentlyContinue |
        Where-Object { $_.InstanceId -match '^USB\\VID_06A3&PID_(0762|0255|075C)\\' }
}
function Hwid([string]$instanceId) { ($instanceId -split '\\')[0..1] -join '\' }
function Has-Filter($d) {
    $p = Get-PnpDeviceProperty -InstanceId $d.InstanceId -KeyName 'DEVPKEY_Device_UpperFilters' -ErrorAction SilentlyContinue
    return [bool]($p.Data -contains 'libusb0')
}
function Run-Tool([string[]]$toolArgs) {
    $out = & $tool @toolArgs 2>&1 | Out-String
    $code = $LASTEXITCODE
    foreach ($l in ($out -split "`r?`n")) { if ($l.Trim()) { $lines.Add('    ' + $l.Trim()) } }
    return $code
}

try {
    if ([Runtime.InteropServices.RuntimeInformation]::OSArchitecture -ne 'X64') {
        Say 'This driver step is for Windows on x64 PCs only. Nothing was changed.'
        Finish 2
    }
    foreach ($f in 'libusb0.sys', 'libusb0.dll', 'install-filter.exe') {
        if (-not (Test-Path (Join-Path $here $f))) { Say "Missing from the installation: $f. Nothing was changed."; Finish 2 }
    }

    $sticks = @(Get-Sticks)
    $replugNeeded = $false

    if ($Remove) {
        if (-not $sticks) { Say 'No X52 is plugged in. Plug it in and run this again.'; Finish 1 }
        foreach ($d in $sticks) {
            $id = Hwid $d.InstanceId
            Say "Taking the filter off $id"
            $code = Run-Tool @('uninstall', "--device=$id")
            if ($code -ne 0) { Say "The filter tool stopped with code $code."; Finish 1 }
        }
        Say 'Done. Unplug the stick and plug it in again.'
        Finish 0
    }

    # 2. The driver files.
    Say 'Copying the driver files into Windows'
    Copy-Item (Join-Path $here 'libusb0.sys') $sys -Force
    Copy-Item (Join-Path $here 'libusb0.dll') $dll -Force
    foreach ($pair in @(@((Join-Path $here 'libusb0.sys'), $sys), @((Join-Path $here 'libusb0.dll'), $dll))) {
        if ((Get-FileHash $pair[0]).Hash -ne (Get-FileHash $pair[1]).Hash) { throw "The copy of $($pair[1]) does not match. No filter was added." }
    }
    $sig = Get-AuthenticodeSignature $sys
    Say ("libusb0.sys signature: {0}" -f $sig.Status)

    # 3. The filter, on the X52 only.
    if (-not $sticks) {
        Say 'The driver files are in place, but no X52 is plugged in. Plug it in and run this again to add the filter.'
        Finish 1
    }
    foreach ($d in $sticks) {
        $id = Hwid $d.InstanceId
        if (Has-Filter $d) { Say "$id already has the filter"; continue }
        Say "Adding the filter to $id"
        $code = Run-Tool @('install', "--device=$id")
        if ($code -ne 0) {
            # The tool registers the filter first and only then asks Windows to restart the stick. That last
            # call can fail with the filter already in place (#251), so look before calling it a failure.
            if (-not (Has-Filter $d)) { throw "The filter tool stopped with code $code." }
            Say "The filter is in place, but Windows could not restart the stick by itself (tool code $code)."
            $replugNeeded = $true
        }
    }

    # 4. Is the stick still fine? Windows needs a moment to load the driver again.
    Start-Sleep -Seconds 4
    $bad = @(Get-Sticks | Where-Object { $_.Status -ne 'OK' -or $_.Problem -ne 'CM_PROB_NONE' })
    if ($bad) {
        Say 'Windows does not accept the stick with the filter. Taking the filter off again.'
        foreach ($d in $bad) { Run-Tool @('uninstall', ("--device=" + (Hwid $d.InstanceId))) | Out-Null }
        Say 'The stick was put back as it was. Unplug it and plug it in again. Tell us at github.com/sbarrak/X52-HOTAS-for-Mac/issues and attach install-driver.log.'
        Finish 1
    }
    if ($replugNeeded) { Say 'Done. Windows could not restart the stick for you, so unplug it and plug it in again now, then open X52 Pro: the screen and lights should answer.'; Finish 0 }
    Say 'Done. Unplug the stick and plug it in again, then open X52 Pro: the screen and lights should answer.'
    Finish 0
} catch {
    Say ("Stopped: " + $_.Exception.Message)
    Finish 1
}
