<#
.SYNOPSIS
    Compiles each .bat file in this folder into a standalone .exe with its matching .ico embedded.
#>
$ErrorActionPreference = 'Stop'

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$sourcesDir = Join-Path $scriptDir 'sources'
if (-not (Test-Path -LiteralPath $sourcesDir -PathType Container)) {
    throw "Sources directory not found: $sourcesDir"
}

$cscPath = Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'
if (-not (Test-Path -LiteralPath $cscPath)) {
    $cscPath = Join-Path $env:WINDIR 'Microsoft.NET\Framework\v4.0.30319\csc.exe'
}
if (-not (Test-Path -LiteralPath $cscPath)) {
    throw 'Could not locate csc.exe (.NET Framework 4.x C# compiler).'
}

$launcherCs = @'
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Reflection;

internal static class Program
{
    private static int Main(string[] args)
    {
        string tempBat = Path.Combine(Path.GetTempPath(), "batwrap_" + Guid.NewGuid().ToString("N") + ".bat");
        try
        {
            Assembly asm = Assembly.GetExecutingAssembly();
            using (Stream resourceStream = asm.GetManifestResourceStream("script.bat"))
            {
                if (resourceStream == null)
                {
                    Console.Error.WriteLine("Embedded script resource not found.");
                    return 1;
                }

                using (FileStream fileStream = new FileStream(tempBat, FileMode.Create, FileAccess.Write, FileShare.None))
                {
                    resourceStream.CopyTo(fileStream);
                }
            }

            List<string> quotedArgs = new List<string>(args.Length);
            foreach (string arg in args)
            {
                if (arg.IndexOfAny(new[] { ' ', '\t', '"' }) >= 0)
                {
                    quotedArgs.Add("\"" + arg.Replace("\"", "\\\"") + "\"");
                }
                else
                {
                    quotedArgs.Add(arg);
                }
            }

            string argTail = quotedArgs.Count > 0 ? " " + string.Join(" ", quotedArgs) : string.Empty;
            string cmdArgs = "/c \"\"" + tempBat + "\"" + argTail + "\"";

            ProcessStartInfo psi = new ProcessStartInfo
            {
                FileName = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.System), "cmd.exe"),
                Arguments = cmdArgs,
                UseShellExecute = false,
                WorkingDirectory = Environment.CurrentDirectory
            };

            using (Process proc = Process.Start(psi))
            {
                if (proc == null)
                {
                    Console.Error.WriteLine("Failed to launch cmd.exe.");
                    return 1;
                }
                proc.WaitForExit();
                return proc.ExitCode;
            }
        }
        finally
        {
            try
            {
                if (File.Exists(tempBat))
                {
                    File.Delete(tempBat);
                }
            }
            catch
            {
                // Ignore cleanup errors on exit.
            }
        }
    }
}
'@

$manifestTemplate = @'
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<assembly xmlns="urn:schemas-microsoft-com:asm.v1" manifestVersion="1.0">
  <trustInfo xmlns="urn:schemas-microsoft-com:asm.v3">
    <security>
      <requestedPrivileges>
        <requestedExecutionLevel level="{0}" uiAccess="false" />
      </requestedPrivileges>
    </security>
  </trustInfo>
</assembly>
'@

$workDir = Join-Path $env:TEMP ("bat2exe_" + [Guid]::NewGuid().ToString("N"))
New-Item -Path $workDir -ItemType Directory -Force | Out-Null

try {
    $csFile = Join-Path $workDir 'Launcher.cs'
    Set-Content -LiteralPath $csFile -Value $launcherCs -Encoding UTF8

    $batFiles = Get-ChildItem -LiteralPath $sourcesDir -Filter '*.bat' -File | Sort-Object Name
    if ($batFiles.Count -eq 0) {
        Write-Host "No .bat files found in $sourcesDir."
        exit 0
    }

    foreach ($bat in $batFiles) {
        $baseName = [System.IO.Path]::GetFileNameWithoutExtension($bat.Name)
        $icoPath = Join-Path $sourcesDir ($baseName + '.ico')
        $exePath = Join-Path $scriptDir ($baseName + '.exe')

        $batContent = Get-Content -LiteralPath $bat.FullName -Raw
        $needsAdmin = ($batContent -match '(?im)\bnet\s+session\b') -or ($batContent -match '(?im)-Verb\s+RunAs\b')
        $execLevel = if ($needsAdmin) { 'requireAdministrator' } else { 'asInvoker' }

        $manifestPath = Join-Path $workDir ($baseName + '.manifest')
        Set-Content -LiteralPath $manifestPath -Value ($manifestTemplate -f $execLevel) -Encoding UTF8

        $tempScriptCopy = Join-Path $workDir 'script.bat'
        Copy-Item -LiteralPath $bat.FullName -Destination $tempScriptCopy -Force

        $cscArgs = @(
            '/nologo',
            '/target:exe',
            '/optimize+',
            "/out:$exePath",
            "/win32manifest:$manifestPath",
            "/resource:$tempScriptCopy,script.bat"
        )

        if (Test-Path -LiteralPath $icoPath) {
            $cscArgs += "/win32icon:$icoPath"
        } else {
            Write-Warning "No matching icon found for $($bat.Name) ($icoPath)."
        }

        $cscArgs += $csFile

        Write-Host "Building $baseName.exe ($execLevel)..."
        $output = & $cscPath @cscArgs 2>&1
        if ($LASTEXITCODE -ne 0) {
            throw "Failed to compile $baseName.exe:`n$($output -join "`n")"
        }
    }

    Write-Host 'All executables built successfully.' -ForegroundColor Green
}
finally {
    if (Test-Path -LiteralPath $workDir) {
        Remove-Item -LiteralPath $workDir -Recurse -Force -ErrorAction SilentlyContinue
    }
}
