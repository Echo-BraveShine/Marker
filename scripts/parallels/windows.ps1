param([Parameter(Mandatory=$true)][string]$Stage,
  [string]$Flutter = 'C:\MarkerValidation\flutter-x64\bin\flutter.bat', [switch]$Checks, [switch]$Portable)
$ErrorActionPreference = 'Stop'
$env:CI = 'true'
$env:FLUTTER_SUPPRESS_ANALYTICS = 'true'
$env:PATH = "$(Split-Path $Flutter);$([Environment]::GetEnvironmentVariable('Path','Machine'));$([Environment]::GetEnvironmentVariable('Path','User'));$env:PATH"
foreach ($candidate in @(
  (Join-Path $env:ProgramFiles 'Git/cmd'),
  (Join-Path $env:LOCALAPPDATA 'Programs/Git/cmd'),
  'C:\MarkerValidation\Git\cmd',
  'C:\MarkerValidation\python',
  (Join-Path $env:LOCALAPPDATA 'MarkerBuildTools')
)) {
  if (Test-Path -LiteralPath $candidate -PathType Container) { $env:PATH = "$candidate;$env:PATH" }
}
if (-not (Get-Command git.exe -ErrorAction SilentlyContinue)) {
  throw 'Git is missing from the guest PATH. Install Git for Windows or add its cmd directory to the guest user PATH.'
}
$script:flutterStep = 0
function Invoke-Flutter {
  $script:flutterStep++
  $log = Join-Path $Stage "flutter-$($script:flutterStep).log"
  [Console]::WriteLine("Running Flutter: $($args -join ' ')")
  $capture = New-Object System.Text.StringBuilder
  $previous = $ErrorActionPreference
  try {
    $ErrorActionPreference = 'Continue'
    & $Flutter @args 2>&1 | ForEach-Object {
      $line = $_.ToString()
      [void]$capture.AppendLine($line)
      [Console]::WriteLine($line)
      [IO.File]::AppendAllText($log, $line + [Environment]::NewLine, [Text.Encoding]::UTF8)
    }
    $code = $LASTEXITCODE
  } finally { $ErrorActionPreference = $previous }
  $script:lastFlutterOutput = $capture.ToString()
  if ($code -ne 0) { throw "Flutter step $($script:flutterStep) failed ($code). Full output: $log" }
}
if (-not (Get-Command nuget.exe -ErrorAction SilentlyContinue)) {
  throw 'NuGet CLI not found. Install nuget.exe in LOCALAPPDATA/MarkerBuildTools before building.'
}
$workRoot = Join-Path $env:SystemDrive 'MarkerBuilds'
New-Item -ItemType Directory -Force $workRoot | Out-Null
$work = Join-Path $workRoot ([guid]::NewGuid().ToString('N').Substring(0,8))
New-Item -ItemType Directory -Path $work | Out-Null
try {
  Expand-Archive -LiteralPath (Join-Path $Stage 'source.zip') -DestinationPath $work
  Push-Location $work
  try {
    Invoke-Flutter --version --machine
    $raw = $script:lastFlutterOutput
    $sdk = $raw.Substring($raw.IndexOf('{')) | ConvertFrom-Json
    $expected = (Get-Content .fvmrc -Raw | ConvertFrom-Json).flutter
    if ($sdk.frameworkVersion -ne $expected) { throw 'Flutter version mismatch' }
    Invoke-Flutter pub get --enforce-lockfile
    if ($Checks) {
      Invoke-Flutter analyze --no-pub
      Invoke-Flutter test --no-pub --concurrency=1
    }
    Invoke-Flutter build windows --release --no-pub
    $bundle = Join-Path $work 'build/windows/x64/runner/Release'
    foreach ($file in 'marker.exe','flutter_windows.dll','data/icudtl.dat','data/app.so') {
      if (-not (Test-Path (Join-Path $bundle $file))) { throw "Missing bundle file: $file" }
    }
    $output = Join-Path $Stage 'output'
    New-Item -ItemType Directory -Force $output | Out-Null
    if ($Portable) {
      $vswhere = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio/Installer/vswhere.exe'
      $vs = & $vswhere -latest -products '*' -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
      if (-not $vs) { throw 'Visual Studio x64 C++ tools not found' }
      . ./.github/release/windows-runtime.ps1
      $crt = Get-MarkerVisualCppRuntime -RedistRoot (Join-Path $vs 'VC/Redist/MSVC')
      foreach ($dll in 'msvcp140.dll','vcruntime140.dll','vcruntime140_1.dll') {
        Copy-Item (Join-Path $crt.FullName $dll) $bundle
      }
      Compress-Archive -Path "$bundle/*" -DestinationPath (Join-Path $output 'Marker-windows-x64.zip')
    } else {
      # Use exactly the same staging, MakeAppx and package verification as CI.
      & python scripts/windows_store.py --pubspec pubspec.yaml --normalized
      if ($LASTEXITCODE -ne 0) { throw 'Invalid Store version' }
      & ./.github/release/windows-store.ps1
      if (-not $?) { throw 'Store packaging failed' }
      $packages = @(Get-ChildItem dist/windows-store -Filter '*.msix')
      if ($packages.Count -ne 1) { throw 'Expected exactly one validated Store MSIX' }
      Copy-Item dist/windows-store/* $output
    }
  } finally { Pop-Location }
  Remove-Item -LiteralPath $work -Recurse -Force
} catch {
  [Console]::WriteLine("Failed build retained in $work")
  throw
}
