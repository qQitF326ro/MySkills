[CmdletBinding()]
param(
    [Parameter(Mandatory = $true, Position = 0)]
    [string]$ScriptPath,

    [ValidateSet("Validate", "Run")]
    [string]$Mode = "Validate",

    [string]$AutoHotkeyPath,

    [string[]]$ScriptArguments = @(),

    [ValidateRange(1, 300)]
    [int]$TimeoutSeconds = 15,

    [string]$Encoding = "UTF-8"
)

Set-StrictMode -Version 2.0
$ErrorActionPreference = "Stop"

function Resolve-AhkScript {
    param([string]$Path)

    $resolved = (Resolve-Path -LiteralPath $Path -ErrorAction Stop).Path
    $item = Get-Item -LiteralPath $resolved -ErrorAction Stop
    if ($item.PSIsContainer -or $item.Extension -ne ".ahk") {
        throw "ScriptPath must point to an .ahk file: $resolved"
    }
    return $item.FullName
}

function Test-AhkV2Executable {
    param([string]$Path)

    if (-not $Path -or -not (Test-Path -LiteralPath $Path -PathType Leaf)) {
        return $false
    }

    $version = (Get-Item -LiteralPath $Path).VersionInfo.FileVersion
    return $version -match "^\s*2(?:\.|$)"
}

function Resolve-AhkV2Executable {
    param([string]$ExplicitPath)

    $archName = if ([Environment]::Is64BitOperatingSystem) {
        "AutoHotkey64.exe"
    } else {
        "AutoHotkey32.exe"
    }

    $candidates = New-Object System.Collections.Generic.List[string]

    # 标准安装位置：C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe（AutoHotkey.exe 为其软链接）
    if ($env:ProgramFiles) {
        $candidates.Add((Join-Path $env:ProgramFiles "AutoHotkey\v2\$archName"))
    }

    if ($ExplicitPath) {
        if (Test-Path -LiteralPath $ExplicitPath -PathType Container) {
            $candidates.Add((Join-Path $ExplicitPath $archName))
        } else {
            $candidates.Add($ExplicitPath)
        }
    }

    if ($env:AHK_V2_EXE) {
        if (Test-Path -LiteralPath $env:AHK_V2_EXE -PathType Container) {
            $candidates.Add((Join-Path $env:AHK_V2_EXE $archName))
        } else {
            $candidates.Add($env:AHK_V2_EXE)
        }
    }

    foreach ($commandName in @($archName, "AutoHotkey.exe")) {
        $command = Get-Command -Name $commandName -ErrorAction SilentlyContinue
        if ($command -and $command.Source) {
            $candidates.Add($command.Source)
        }
    }

    $programRoots = @()
    if ($env:ProgramFiles) {
        $programRoots += $env:ProgramFiles
    }
    if (${env:ProgramFiles(x86)}) {
        $programRoots += ${env:ProgramFiles(x86)}
    }

    foreach ($root in $programRoots) {
        $candidates.Add((Join-Path $root "AutoHotkey\v2\$archName"))
        $candidates.Add((Join-Path $root "AutoHotkey\$archName"))
    }

    $seen = @{}
    foreach ($candidate in $candidates) {
        if (-not $candidate) {
            continue
        }
        $fullPath = [System.IO.Path]::GetFullPath($candidate)
        if ($seen.ContainsKey($fullPath)) {
            continue
        }
        $seen[$fullPath] = $true
        if (Test-AhkV2Executable -Path $fullPath) {
            return $fullPath
        }
    }

    throw "AutoHotkey v2 executable not found. Use -AutoHotkeyPath or set AHK_V2_EXE."
}

function Quote-WindowsArgument {
    param([AllowEmptyString()][string]$Value)

    if ($Value -eq "") {
        return '""'
    }
    if ($Value -notmatch '[\s"]') {
        return $Value
    }

    $escaped = $Value -replace '(\\*)"', '$1$1\"'
    $escaped = $escaped -replace '(\\+)$', '$1$1'
    return '"' + $escaped + '"'
}

$scriptFullPath = Resolve-AhkScript -Path $ScriptPath
$ahkExe = Resolve-AhkV2Executable -ExplicitPath $AutoHotkeyPath

$arguments = New-Object System.Collections.Generic.List[string]
$arguments.Add("/ErrorStdOut=$Encoding")
if ($Mode -eq "Validate") {
    $arguments.Add("/Validate")
}
$arguments.Add($scriptFullPath)
foreach ($item in $ScriptArguments) {
    $arguments.Add($item)
}

$quotedArguments = foreach ($item in $arguments) {
    Quote-WindowsArgument -Value $item
}

$startInfo = New-Object System.Diagnostics.ProcessStartInfo
$startInfo.FileName = $ahkExe
$startInfo.Arguments = $quotedArguments -join " "
$startInfo.WorkingDirectory = [System.IO.Path]::GetDirectoryName($scriptFullPath)
$startInfo.UseShellExecute = $false
$startInfo.CreateNoWindow = $true
$startInfo.RedirectStandardOutput = $true
$startInfo.RedirectStandardError = $true
$startInfo.EnvironmentVariables["AHK_TESTING"] = "1"

$process = New-Object System.Diagnostics.Process
$process.StartInfo = $startInfo
$stdoutBuffer = New-Object System.IO.MemoryStream
$stderrBuffer = New-Object System.IO.MemoryStream

try {
    if (-not $process.Start()) {
        throw "Failed to start AutoHotkey."
    }

    $stdoutTask = $process.StandardOutput.BaseStream.CopyToAsync($stdoutBuffer)
    $stderrTask = $process.StandardError.BaseStream.CopyToAsync($stderrBuffer)
    $completed = $process.WaitForExit($TimeoutSeconds * 1000)

    if (-not $completed) {
        try {
            $process.Kill()
        } catch {
            Write-Warning "Failed to terminate timed-out AutoHotkey process $($process.Id): $($_.Exception.Message)"
        }
        [Console]::Error.WriteLine(
            "AutoHotkey exceeded the $TimeoutSeconds second timeout: $scriptFullPath"
        )
        exit 124
    }

    $process.WaitForExit()
    $stdoutTask.Wait()
    $stderrTask.Wait()
    $textEncoding = [System.Text.Encoding]::GetEncoding($Encoding)
    $stdout = $textEncoding.GetString($stdoutBuffer.ToArray())
    $stderr = $textEncoding.GetString($stderrBuffer.ToArray())

    if ($stdout) {
        [Console]::Out.Write($stdout)
    }
    if ($stderr) {
        [Console]::Error.Write($stderr)
    }
    if ($process.ExitCode -ne 0) {
        exit $process.ExitCode
    }

    Write-Output "AutoHotkey v2 $Mode passed: $scriptFullPath (exe: $ahkExe)"
    exit 0
} finally {
    $stdoutBuffer.Dispose()
    $stderrBuffer.Dispose()
    $process.Dispose()
}
