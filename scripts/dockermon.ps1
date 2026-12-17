# Вибірка ресурсів контейнерів (docker stats) кожні -Interval секунд у CSV.
# Використання: powershell -File scripts/dockermon.ps1 -Out reports\docker\load-dockerstats.csv
param(
  [Parameter(Mandatory = $true)][string]$Out,
  [int]$Interval = 5,
  [string[]]$Containers = @('travel_planner_web', 'travel_planner_db')
)
$inv = [System.Globalization.CultureInfo]::InvariantCulture
function ToMB($s) {
  # "123.4MiB", "1.2GiB", "800KiB"
  if ($s -match '^([\d\.]+)\s*(KiB|MiB|GiB|B)') {
    $v = [double]::Parse($Matches[1], $inv)
    switch ($Matches[2]) { 'KiB' { $v / 1024 } 'MiB' { $v } 'GiB' { $v * 1024 } default { $v / 1MB } }
  } else { 0 }
}
$dir = Split-Path -Parent $Out
if ($dir -and -not (Test-Path $dir)) { New-Item -ItemType Directory -Force $dir | Out-Null }
'time,web_cpu_pct,web_mem_mb,db_cpu_pct,db_mem_mb,web_pids,db_pids' | Out-File -Encoding ascii $Out
while ($true) {
  $rows = docker stats --no-stream --format '{{.Name}};{{.CPUPerc}};{{.MemUsage}};{{.PIDs}}' @Containers 2>$null
  $m = @{}
  foreach ($r in $rows) {
    $f = $r -split ';'
    if ($f.Count -ge 4) {
      $m[$f[0]] = @{ cpu = [double]::Parse(($f[1] -replace '%', ''), $inv); mem = (ToMB (($f[2] -split '/')[0].Trim())); pids = $f[3] }
    }
  }
  $w = $m['travel_planner_web']; $d = $m['travel_planner_db']
  $line = (Get-Date -Format 'yyyy-MM-ddTHH:mm:ss') + ',' +
    $(if ($w) { $w.cpu.ToString('F1', $inv) } else { '0' }) + ',' + $(if ($w) { $w.mem.ToString('F1', $inv) } else { '0' }) + ',' +
    $(if ($d) { $d.cpu.ToString('F1', $inv) } else { '0' }) + ',' + $(if ($d) { $d.mem.ToString('F1', $inv) } else { '0' }) + ',' +
    $(if ($w) { $w.pids } else { '0' }) + ',' + $(if ($d) { $d.pids } else { '0' })
  Add-Content -Encoding ascii -Path $Out -Value $line
  Start-Sleep -Seconds $Interval
}
