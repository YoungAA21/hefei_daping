$ErrorActionPreference = 'Stop'
$taskName = 'JifangDashboard-4173'
$projectRoot = $PSScriptRoot
$identity = [Security.Principal.WindowsIdentity]::GetCurrent()
$windowsPrincipal = New-Object Security.Principal.WindowsPrincipal($identity)
if (-not $windowsPrincipal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    throw 'Right-click deploy-hosted.bat and select Run as administrator.'
}

$node = (Get-Command node.exe -CommandType Application | Select-Object -First 1).Source
$vite = Join-Path $projectRoot 'node_modules\vite\bin\vite.js'
if (-not (Test-Path -LiteralPath $vite -PathType Leaf)) {
    throw 'Project dependencies are missing. Install them in the project directory and run deployment again.'
}

$existing = Get-ScheduledTask -TaskName $taskName -TaskPath '\' -ErrorAction SilentlyContinue
if ($existing -and $existing.Actions[0].WorkingDirectory -ne $projectRoot) {
    throw "Scheduled task $taskName belongs to a different project directory. Use the original directory or review the old task in Task Scheduler."
}
if (($existing.State -ne 'Running') -and
    (Get-NetTCPConnection -LocalPort 4173 -State Listen -ErrorAction SilentlyContinue)) {
    throw 'Port 4173 is already in use. Stop the old start.bat server before the first hosted deployment.'
}

# Alternate between two build outputs so a failed build leaves the current deployment available.
$runtimeDir = Join-Path $projectRoot '.dashboard-runtime'
$firstSlot = Join-Path $runtimeDir 'release-a'
$secondSlot = Join-Path $runtimeDir 'release-b'
$release = $firstSlot
if ($existing -and $existing.Actions[0].Arguments.EndsWith(('"{0}"' -f $firstSlot), [StringComparison]::OrdinalIgnoreCase)) {
    $release = $secondSlot
}
foreach ($directory in @($runtimeDir, $release)) {
    $item = Get-Item -LiteralPath $directory -Force -ErrorAction SilentlyContinue
    if ($item -and ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
        throw "The deployment directory must not be a link: $directory"
    }
}

Write-Host 'Building the production release...'
Push-Location -LiteralPath $projectRoot
try {
    & $node $vite build --outDir $release
    if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath (Join-Path $release 'index.html') -PathType Leaf)) {
        throw 'Build failed. The current hosted release is still selected.'
    }
} finally {
    Pop-Location
}

$previousXml = if ($existing) { Export-ScheduledTask -TaskName $taskName -TaskPath '\' }
$arguments = '"{0}" preview --mode production --host 0.0.0.0 --port 4173 --strictPort --outDir "{1}"' -f $vite, $release
$argumentsXml = [Security.SecurityElement]::Escape($arguments)
$nodeXml = [Security.SecurityElement]::Escape($node)
$directoryXml = [Security.SecurityElement]::Escape($projectRoot)
$start = (Get-Date).AddMinutes(1).ToString('yyyy-MM-ddTHH:mm:ss')
$taskXml = @"
<Task version="1.3" xmlns="http://schemas.microsoft.com/windows/2004/02/mit/task">
  <Triggers>
    <BootTrigger><Enabled>true</Enabled></BootTrigger>
    <TimeTrigger>
      <Repetition><Interval>PT1M</Interval></Repetition>
      <StartBoundary>$start</StartBoundary>
      <Enabled>true</Enabled>
    </TimeTrigger>
  </Triggers>
  <Principals>
    <Principal id="Dashboard">
      <UserId>$($identity.User.Value)</UserId>
      <LogonType>S4U</LogonType>
      <RunLevel>LeastPrivilege</RunLevel>
    </Principal>
  </Principals>
  <Settings>
    <MultipleInstancesPolicy>IgnoreNew</MultipleInstancesPolicy>
    <DisallowStartIfOnBatteries>false</DisallowStartIfOnBatteries>
    <StopIfGoingOnBatteries>false</StopIfGoingOnBatteries>
    <ExecutionTimeLimit>PT0S</ExecutionTimeLimit>
  </Settings>
  <Actions Context="Dashboard">
    <Exec>
      <Command>$nodeXml</Command>
      <Arguments>$argumentsXml</Arguments>
      <WorkingDirectory>$directoryXml</WorkingDirectory>
    </Exec>
  </Actions>
</Task>
"@

try {
    if ($existing) {
        Disable-ScheduledTask -TaskName $taskName -TaskPath '\' | Out-Null
        if ($existing.State -eq 'Running') {
            Stop-ScheduledTask -TaskName $taskName -TaskPath '\'
        }
    }
    Register-ScheduledTask -TaskName $taskName -TaskPath '\' -Xml $taskXml -Force | Out-Null
    Start-ScheduledTask -TaskName $taskName -TaskPath '\'

    $expectedPage = Get-Content -LiteralPath (Join-Path $release 'index.html') -Raw -Encoding UTF8
    $ready = $false
    for ($attempt = 0; $attempt -lt 20; $attempt++) {
        Start-Sleep -Seconds 1
        try {
            $page = Invoke-WebRequest -Uri 'http://127.0.0.1:4173/' -UseBasicParsing -TimeoutSec 2
            $task = Get-ScheduledTask -TaskName $taskName -TaskPath '\'
            if ($page.StatusCode -eq 200 -and $page.Content -ceq $expectedPage -and $task.State -eq 'Running') {
                $ready = $true
                break
            }
        } catch {
            # The scheduled process may still be starting.
        }
    }
    if (-not $ready) {
        $result = (Get-ScheduledTaskInfo -TaskName $taskName -TaskPath '\').LastTaskResult
        throw "Startup check on port 4173 failed. Scheduled task LastTaskResult=$result."
    }
} catch {
    $deployError = $_
    try {
        $failedTask = Get-ScheduledTask -TaskName $taskName -TaskPath '\' -ErrorAction SilentlyContinue
        if ($failedTask) {
            Disable-ScheduledTask -TaskName $taskName -TaskPath '\' | Out-Null
            if ($failedTask.State -eq 'Running') {
                Stop-ScheduledTask -TaskName $taskName -TaskPath '\'
            }
        }
        if ($previousXml) {
            Register-ScheduledTask -TaskName $taskName -TaskPath '\' -Xml $previousXml -Force | Out-Null
            if ($existing.State -eq 'Running') {
                Start-ScheduledTask -TaskName $taskName -TaskPath '\'
            }
        }
    } catch {
        Write-Warning "Could not restore the previous scheduled task: $($_.Exception.Message)"
    }
    throw $deployError
}

Write-Host 'Hosted deployment successful. Scheduled task JifangDashboard-4173 is enabled. Open port 4173 on this server.'
