# Make-Release.ps1 - the download of DFUnitTestBuilder: DFUnitTestBuilder-<version>.zip, made from this workspace.
#
#     powershell -NoProfile -ExecutionPolicy Bypass -File Tools\Make-Release.ps1 -Version 1.0.0 [-OutFolder <folder>]
#
# The program is built fresh with df-cli into a temporary folder - never into Programs\ - and the zip gets what it
# needs to run, in the workspace layout its Config.ws expects:
#
#     DFUnitTestBuilder\Programs\   DFUnitTestBuilder64.exe, Config.ws, the CodeJock 24.3 controls (registration-free)
#     DFUnitTestBuilder\AppHtml\    WebUI, CssThemes, RDCFlexTron - the About page and the theme (FlexTron)
#     DFUnitTestBuilder\Bitmaps\    RDCFlexTron - the theme's glyphs; UnitTestBuilder.ico - the window's and the view's
#                                   icon (Set Icon finds it only on the Bitmaps path at run time, not in DfPkg\)
#     DFUnitTestBuilder\Data\       Filelist.cfg - the program opens no table, but the runtime wants a filelist
#     DFUnitTestBuilder\Help\       DFUnitTestBuilder.html - the help page (F1)
#     DFUnitTestBuilder\            README.md, LICENSE
#
# The AppHtml and Bitmaps folders are installed by the Studio (or df-cli config) from the packages, and the .ocx
# files are copied into Programs\ by the Studio: open the workspace in the Studio once before running this.
# The zip goes into OutFolder (default: the TEMP folder); nothing in the workspace is changed.
param(
    [Parameter(Mandatory = $true)][string]$Version,
    [string]$OutFolder = $env:TEMP
)
$ErrorActionPreference = 'Stop'
$ws     = Split-Path $PSScriptRoot -Parent
$dfcli  = Join-Path (Get-ItemProperty 'HKLM:\SOFTWARE\Data Access Worldwide\DataFlex\26.0\Defaults').VDFRootDir 'Bin64\df-cli.exe'
$work   = Join-Path $env:TEMP "DFUnitTestBuilder-release-$Version"
$build  = Join-Path $work 'build'
$pkg    = Join-Path $work 'DFUnitTestBuilder'
$zip    = Join-Path $OutFolder "DFUnitTestBuilder-$Version.zip"

if (Test-Path $work) { Remove-Item $work -Recurse -Force }
New-Item -ItemType Directory -Force $build, "$pkg\Programs", "$pkg\AppHtml", "$pkg\Bitmaps", "$pkg\Data", "$pkg\Help" | Out-Null

# The build: from the TEMP folder, as df-cli writes a scratch file into the current folder. df-cli also rewrites
# the compiler's listing and dependency files in AppSrc\ (DFUnitTestBuilder.x64.prn/.dep) - left new, the Studio
# would then see "no changes" and skip its next compile, and debug a program that does not match its .dbg. So
# they are kept first, and put back as they were.
$keep = Join-Path $work 'studio'
New-Item -ItemType Directory -Force $keep | Out-Null
$studioFiles = Get-ChildItem "$ws\AppSrc\DFUnitTestBuilder.x64.*" -ErrorAction SilentlyContinue
$studioFiles | Copy-Item -Destination $keep
Push-Location $work
try {
    & $dfcli build-file "$ws\AppSrc\DFUnitTestBuilder.src" --workspace "$ws\DFUnitTestBuilder.sws" `
        --cfg "$ws\AppSrc\DFUnitTestBuilder.cfg" --toolchain 26.0.0+windows-64 --output-dir $build --rebuild
    if ($LASTEXITCODE -ne 0) { throw "df-cli could not build DFUnitTestBuilder.src (exit code $LASTEXITCODE)." }
} finally {
    Pop-Location
    Get-ChildItem "$ws\AppSrc\DFUnitTestBuilder.x64.*" -ErrorAction SilentlyContinue |
        Where-Object { -not (Test-Path (Join-Path $keep $_.Name)) } | Remove-Item -Force
    Get-ChildItem $keep | Copy-Item -Destination "$ws\AppSrc" -Force
}

$ocx = Get-ChildItem "$ws\Programs\Codejock.*.ocx"
if ($ocx.Count -ne 3) { throw "Programs\ has $($ocx.Count) CodeJock .ocx files, not 3: open the workspace in the Studio and compile once." }
Copy-Item "$build\DFUnitTestBuilder64.exe" "$pkg\Programs"
Copy-Item "$ws\Programs\Config.ws" "$pkg\Programs"
Copy-Item $ocx.FullName "$pkg\Programs"
foreach ($d in 'WebUI', 'CssThemes', 'RDCFlexTron') {
    if (-not (Test-Path "$ws\AppHtml\$d")) { throw "AppHtml\$d is missing: open the workspace in the Studio once." }
    Copy-Item "$ws\AppHtml\$d" "$pkg\AppHtml" -Recurse
}
Copy-Item "$ws\Bitmaps\RDCFlexTron" "$pkg\Bitmaps" -Recurse
Copy-Item "$ws\Bitmaps\UnitTestBuilder.ico" "$pkg\Bitmaps"
Copy-Item "$ws\Data\Filelist.cfg" "$pkg\Data"
Copy-Item "$ws\Help\DFUnitTestBuilder.html" "$pkg\Help"     # F1
Copy-Item "$ws\README.md", "$ws\LICENSE" $pkg

if (Test-Path $zip) { Remove-Item $zip -Force }
Compress-Archive -Path $pkg -DestinationPath $zip
"Written: $zip  ($([math]::Round((Get-Item $zip).Length / 1MB, 1)) MB)"
