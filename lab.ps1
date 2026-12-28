#requires -Version 7.0
[CmdletBinding()]
param(
  [Parameter(Position = 0)]
  [ValidateSet('init', 'test', 'plan', 'apply', 'destroy', 'inventory')]
  [string] $Action = 'plan'
)

$ErrorActionPreference = 'Stop'
$tofu = (Get-Command tofu -CommandType Application).Source
$privateDir = Join-Path $PSScriptRoot '.local'
$lab = Join-Path $PSScriptRoot 'stacks/lab'
$settings = Join-Path $privateDir 'variables/lab.tfvars.json'
$mirror = Join-Path $privateDir 'providers'
if (!(Test-Path -LiteralPath $mirror)) {
  $mirror = Join-Path $PSScriptRoot 'stacks/vpn-cascade/.terraform/providers'
}

$emptyHome = Join-Path $privateDir 'lab/home'
New-Item -ItemType Directory -Force -Path $emptyHome | Out-Null
foreach ($subdir in 'variables/tests', 'credentials', 'inventory', 'state/lab') {
  New-Item -ItemType Directory -Force -Path (Join-Path $privateDir $subdir) | Out-Null
}
$cliConfig = Join-Path $privateDir 'offline.tfrc'
Set-Content -LiteralPath $cliConfig -Value 'disable_checkpoint = true' -Encoding utf8NoBOM

function Invoke-LabTofu([string] $Directory, [string[]] $Arguments) {
  $start = [Diagnostics.ProcessStartInfo]::new($tofu)
  $start.WorkingDirectory = $Directory
  $start.UseShellExecute = $false
  foreach ($arg in $Arguments) { $start.ArgumentList.Add($arg) }

  # Start without cloud profiles, injected CLI arguments, TF_VAR_* or debug logs.
  $envMap = $start.Environment
  $envMap.Clear()
  foreach ($key in 'PATH', 'SystemRoot', 'TEMP', 'TMP', 'TMPDIR', 'PATHEXT', 'LANG') {
    if (Test-Path "Env:$key") { $envMap[$key] = [Environment]::GetEnvironmentVariable($key) }
  }
  $envMap['HOME'] = $emptyHome
  $envMap['USERPROFILE'] = $emptyHome
  $envMap['APPDATA'] = $emptyHome
  $envMap['TF_CLI_CONFIG_FILE'] = $cliConfig
  $envMap['CHECKPOINT_DISABLE'] = '1'
  $envMap['AWS_EC2_METADATA_DISABLED'] = 'true'
  $envMap['HTTP_PROXY'] = $envMap['HTTPS_PROXY'] = 'http://127.0.0.1:1'
  if ($Directory -eq $lab) {
    $envMap['TF_DATA_DIR'] = Join-Path $privateDir 'lab/data'
    if ($localIp) {
      $envMap['NO_PROXY'] = $localIp
      $envMap['AWS_ENDPOINT_URL'] = "http://$($localIp):4566"
    }
  }

  $process = [Diagnostics.Process]::Start($start)
  $process.WaitForExit()
  if ($process.ExitCode -ne 0) { throw "tofu $($Arguments[0]) failed." }
}

function Initialize-LabRoot([string] $Directory) {
  if (!(Test-Path -LiteralPath $mirror -PathType Container)) {
    throw 'Missing offline providers. See the setup section in docs/lab.md.'
  }
  Invoke-LabTofu $Directory @('init', '-input=false', '-lockfile=readonly', "-plugin-dir=$mirror")
  Invoke-LabTofu $Directory @('validate')
}

if (Get-ChildItem -LiteralPath $lab -File -Force | Where-Object Name -Match 'override\.(tf|tofu)(\.json)?$|\.tfvars(\.json)?$') {
  throw 'Remove overrides and variable files from stacks/lab. Use .local/variables/lab.tfvars.json.'
}

$localIp = $null
if ($Action -eq 'inventory') {
  $inventory = Join-Path $PSScriptRoot 'stacks/inventory'
  $snapshot = Join-Path $privateDir 'inventory/observations.tfvars.json'
  if (!(Test-Path -LiteralPath $snapshot -PathType Leaf)) {
    throw 'Missing private inventory. See docs/inventory.md.'
  }
  Invoke-LabTofu $inventory @('plan', '-input=false', '-refresh=false', '-lock=false', "-var-file=$snapshot")
  return
}
if ($Action -eq 'test') {
  # Only the stack code and mocks enter these roots. No live backend or auto-loaded inputs.
  foreach ($stack in 'aws', 'vpn-cascade') {
    $source = Join-Path $PSScriptRoot "stacks/$stack"
    $root = Join-Path $privateDir $stack
    New-Item -ItemType Directory -Force -Path "$root/tests" | Out-Null
    $files = 'main.tf', 'variables.tf', 'outputs.tf', 'providers.tf', 'versions.tf', '.terraform.lock.hcl'
    if ($stack -eq 'aws') { $files += 'public-dns.tf' }
    $unexpected = Get-ChildItem -LiteralPath $root -Force -File | Where-Object Name -NotIn $files
    $extraTests = Get-ChildItem -LiteralPath "$root/tests" -Force -File | Where-Object Name -ne 'sandbox.tftest.hcl'
    if ($unexpected -or $extraTests) { throw "Unexpected files in .local/$stack. Keep this test directory isolated." }
    foreach ($file in $files + 'tests/sandbox.tftest.hcl') {
      Copy-Item -LiteralPath "$source/$file" -Destination "$root/$file"
    }
    Initialize-LabRoot $root
    $testArgs = @('test')
    if ($VerbosePreference -eq 'Continue') { $testArgs += '-verbose' }
    $inputs = Join-Path $privateDir "variables/tests/$stack.tfvars.json"
    if (Test-Path -LiteralPath $inputs) { $testArgs += "-var-file=$inputs" }
    Invoke-LabTofu $root $testArgs
  }
  Initialize-LabRoot $lab
  Invoke-LabTofu $lab @('test')
  foreach ($stack in 'gcp', 'selectel', 'inventory') {
    Invoke-LabTofu (Join-Path $PSScriptRoot "stacks/$stack") @('test')
  }
  return
}

if ($Action -eq 'init') {
  Initialize-LabRoot $lab
  return
}

if (!(Test-Path -LiteralPath $settings)) {
  throw 'Copy stacks/lab/lab.tfvars.json.example to .local/variables/lab.tfvars.json and set localstack_ip.'
}
$localIp = (Get-Content -LiteralPath $settings -Raw | ConvertFrom-Json).localstack_ip
if ($localIp -isnot [string] -or $localIp -notmatch '^(127\.|10\.|192\.168\.|172\.(1[6-9]|2[0-9]|3[01])\.)' -or
    ![ipaddress]::TryParse($localIp, [ref]$null) -or ([ipaddress]$localIp).ToString() -cne $localIp) {
  throw 'Only loopback and private IPv4 literals are allowed.'
}
try {
  $health = Invoke-RestMethod -Uri "http://$($localIp):4566/_localstack/health" -NoProxy -MaximumRedirection 0 -TimeoutSec 5
  if ($health.services.route53 -notin 'available', 'running') { throw 'Route 53 unavailable.' }
} catch {
  throw 'LocalStack Route 53 is unavailable. Check .local/variables/lab.tfvars.json and the emulator.'
}
Invoke-LabTofu $lab @($Action.ToLowerInvariant(), "-var-file=$settings")
