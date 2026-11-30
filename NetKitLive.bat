@echo off
setlocal
title NetKit Live V2
chcp 65001 >nul 2>&1
mode con: cols=116 lines=38 >nul 2>&1
set "NKFILE=%~f0"
where powershell >nul 2>&1
if errorlevel 1 (
  echo PowerShell was not found on this PC.
  pause
  exit /b 1
)
echo Starting NetKit Live ...
powershell -NoProfile -ExecutionPolicy Bypass -Command "$t=[IO.File]::ReadAllText($env:NKFILE); $m='#==PS'+'CODE==#'; $i=$t.LastIndexOf($m); Invoke-Expression ($t.Substring($i))"
if errorlevel 1 pause
endlocal
exit /b 0
#==PSCODE==#
# ============================================================
#  NETKIT LIVE - ULTIMATE EDITION
#  Animated live network dashboard (PowerShell 5.1, Windows 10/11)
#  Keys: Q quit | T theme | P pause | M mute | R reset | S snapshot
# ============================================================
$ErrorActionPreference = 'SilentlyContinue'
$ESC = [string][char]27
$RST = $ESC + '[0m'
$BOLD = $ESC + '[1m'
try { [Console]::OutputEncoding = New-Object System.Text.UTF8Encoding($false) } catch {}

# ---------------- user options ----------------
$USE_PUBLIC_IP = $true            # $false = never contact ip-api.com (no public IP / ISP shown)
$CREDIT = ''                      # put your name here, e.g. 'by Your Name' (shown on intro and footer)
$T_INET = '1.1.1.1'
$T_CLOUD = '8.8.8.8'
$DNSHOSTS = @('google.com', 'cloudflare.com', 'microsoft.com', 'wikipedia.org')
$FRAME_MS = 80

# ---------------- enable ANSI (VT) in the console ----------------
try {
  Add-Type -Namespace NK -Name Con -MemberDefinition @'
[DllImport("kernel32.dll")] public static extern IntPtr GetStdHandle(int n);
[DllImport("kernel32.dll")] public static extern bool GetConsoleMode(IntPtr h, out int m);
[DllImport("kernel32.dll")] public static extern bool SetConsoleMode(IntPtr h, int m);
'@
  $hOut = [NK.Con]::GetStdHandle(-11)
  $cm = 0
  [void][NK.Con]::GetConsoleMode($hOut, [ref]$cm)
  [void][NK.Con]::SetConsoleMode($hOut, ($cm -bor 4))
} catch {}

# ---------------- glyphs (built from char codes, file stays ASCII) ----------------
$G = @{
  tl = [string][char]0x256D; tr = [string][char]0x256E; bl = [string][char]0x2570; br = [string][char]0x256F
  hz = [string][char]0x2500; vt = [string][char]0x2502; dh = [string][char]0x2550; dash = [string][char]0x254C
  dot = [string][char]0x25CF; sm = [string][char]0x2022; full = [string][char]0x2588; light = [string][char]0x2591
  up = [string][char]0x25B2; dn = [string][char]0x25BC; cross = [string][char]0x00D7; mid = [string][char]0x00B7
}
$SPK = @()
foreach ($c in 0x2581..0x2588) { $SPK += [string][char]$c }
$PULSE = @(7, 5, 3, 2, 2, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0)
$FONT = @{
  N = @('#   #', '##  #', '# # #', '#  ##', '#   #')
  E = @('#####', '#    ', '#### ', '#    ', '#####')
  T = @('#####', '  #  ', '  #  ', '  #  ', '  #  ')
  K = @('#   #', '#  # ', '###  ', '#  # ', '#   #')
  I = @('###', ' # ', ' # ', ' # ', '###')
}

# ---------------- basic helpers ----------------
function F($c) { return ($ESC + '[38;2;' + $c[0] + ';' + $c[1] + ';' + $c[2] + 'm') }
function B($c) { return ($ESC + '[48;2;' + $c[0] + ';' + $c[1] + ';' + $c[2] + 'm') }
function Mix($a, $b, [double]$t) {
  if ($t -lt 0) { $t = 0 }
  if ($t -gt 1) { $t = 1 }
  return @([int]($a[0] + ($b[0] - $a[0]) * $t), [int]($a[1] + ($b[1] - $a[1]) * $t), [int]($a[2] + ($b[2] - $a[2]) * $t))
}
function Spc([int]$n) { if ($n -le 0) { return '' } else { return (' ' * $n) } }
function Rep([string]$str, [int]$n) { if ($n -le 0) { return '' } else { return ($str * $n) } }
$ansiRx = New-Object System.Text.RegularExpressions.Regex('\x1b\[[0-9;?]*[A-Za-z]')
function VLen([string]$str) { return $ansiRx.Replace($str, '').Length }
function ClipTo([string]$str, [int]$w) {
  $sb = New-Object System.Text.StringBuilder
  $vis = 0; $i = 0; $n = $str.Length
  while ($i -lt $n) {
    $ch = $str[$i]
    if ($ch -eq [char]27) {
      $j = $i + 1
      while ($j -lt $n -and -not [char]::IsLetter($str[$j])) { $j++ }
      $len = [Math]::Min($j - $i + 1, $n - $i)
      [void]$sb.Append($str.Substring($i, $len))
      $i = $j + 1
    } else {
      if ($vis -ge $w) { break }
      [void]$sb.Append($ch); $vis++; $i++
    }
  }
  [void]$sb.Append($RST)
  return $sb.ToString()
}
function Pad([string]$str, [int]$w) {
  $n = VLen $str
  if ($n -lt $w) { return ($str + (' ' * ($w - $n))) }
  if ($n -gt $w) { return (ClipTo $str $w) }
  return $str
}
function Trunc([string]$str, [int]$n) {
  if ($str.Length -le $n) { return $str }
  if ($n -le 1) { return $str.Substring(0, [Math]::Max(0, $n)) }
  return ($str.Substring(0, $n - 1) + '~')
}
function Ctr([string]$str, [int]$w) {
  $n = $str.Length
  if ($n -ge $w) { return $str.Substring(0, $w) }
  $l = [int][Math]::Floor(($w - $n) / 2)
  return ((' ' * $l) + $str + (' ' * ($w - $n - $l)))
}
function LatCol([double]$ms) {
  if ($ms -lt 0) { return $RED }
  if ($ms -le 40) { return $GRN }
  if ($ms -le 110) { return (Mix $GRN $YEL (($ms - 40) / 70.0)) }
  if ($ms -le 250) { return (Mix $YEL $RED (($ms - 110) / 140.0)) }
  return $RED
}
function FmtMs([double]$v) {
  if ($v -lt 0) { return 'timeout' }
  if ($v -lt 1) { return '<1 ms' }
  return (([string][int][Math]::Round($v)) + ' ms')
}
function FmtRate([double]$bps) {
  if ($bps -ge 1e9) { return ('{0:N2} Gbps' -f ($bps / 1e9)) }
  if ($bps -ge 1e6) { return ('{0:N1} Mbps' -f ($bps / 1e6)) }
  if ($bps -ge 1e3) { return ('{0:N0} Kbps' -f ($bps / 1e3)) }
  return ('{0:N0} bps' -f $bps)
}
function FmtSize([double]$b) {
  if ($b -ge 1073741824) { return ('{0:N2} GB' -f ($b / 1073741824)) }
  if ($b -ge 1048576) { return ('{0:N1} MB' -f ($b / 1048576)) }
  if ($b -ge 1024) { return ('{0:N0} KB' -f ($b / 1024)) }
  return ('{0:N0} B' -f $b)
}
function FmtDur([double]$sec) {
  $ts = [TimeSpan]::FromSeconds([Math]::Max(0, $sec))
  if ($ts.TotalHours -ge 1) { return ('{0:00}:{1:00}:{2:00}' -f [int][Math]::Floor($ts.TotalHours), $ts.Minutes, $ts.Seconds) }
  return ('{0:00}:{1:00}' -f $ts.Minutes, $ts.Seconds)
}

# ---------------- colors ----------------
$GRN = @(46, 230, 130); $YEL = @(255, 196, 40); $RED = @(255, 72, 88); $WHT = @(236, 241, 250)
$DIM = @(120, 132, 156); $DIM2 = @(52, 62, 84); $INK = @(10, 12, 20)
$eGRN = F $GRN; $eYEL = F $YEL; $eRED = F $RED; $eWHT = F $WHT
$eDIM = F $DIM; $eDIM2 = F $DIM2; $eINK = F $INK
$bGRN = B $GRN; $bYEL = B $YEL; $bRED = B $RED; $bDIM = B $DIM2

$THEMES = @(
  @{ n = 'Aurora'; a = @(0, 229, 255); b = @(140, 100, 255) },
  @{ n = 'Matrix'; a = @(0, 255, 140); b = @(0, 150, 90) },
  @{ n = 'Sunset'; a = @(255, 170, 60); b = @(255, 70, 130) },
  @{ n = 'Ocean'; a = @(70, 160, 255); b = @(0, 230, 200) },
  @{ n = 'Sakura'; a = @(255, 125, 200); b = @(190, 150, 255) }
)

# ---------------- state ----------------
$sw = [System.Diagnostics.Stopwatch]::StartNew()
$S = @{
  th = 0; quit = $false; paused = $false; mute = $false; err = ''; fps = 12.0
  nic = $null; info = $null; nicT = -100000; bwT = -1; rx0 = $null; tx0 = 0.0; rxL = 0.0; txL = 0.0
  dl = 0.0; ul = 0.0; dlPeak = 0.0; ulPeak = 0.0; rxTot = 0.0; txTot = 0.0
  dls = (New-Object System.Collections.ArrayList); uls = (New-Object System.Collections.ArrayList)
  wproc = $null; wifiT = -100000; ssid = ''; sig = -1
  pubTask = $null; pubWc = $null; pubT = -100000; pubOk = -1; pubIp = ''; isp = ''; loc = ''; pubRefresh = $false
  ev = (New-Object System.Collections.ArrayList); toast = ''; toastK = 'info'; toastUntil = 0; spikeT = -100000
  outages = 0; downSince = -1; downTotal = 0.0; downMax = 0.0; t0 = 0
  ht = 0.0; hd = 0.0; win = @{ avg = -1.0; loss = 0.0; jit = 0.0; min = 0.0; max = 0.0; n = 0 }
  reveal = 0; lutA = @(); lutL = @(); lutH = @()
}
function New-Probe($name, $addr, [int]$every) {
  return @{
    name = $name; addr = $addr; every = $every; ping = (New-Object System.Net.NetworkInformation.Ping)
    task = $null; t0 = -100000; s = (New-Object System.Collections.ArrayList)
    up = $null; prev = $null; fails = 0; sent = 0; lost = 0; okc = 0; sum = 0.0; min = 999999.0; max = 0.0; last = -2.0
  }
}
$PG = New-Probe 'Gateway' $null 1000
$PI = New-Probe 'Internet' $T_INET 1000
$PC = New-Probe 'Cloud' $T_CLOUD 1000
$DNSP = @{
  name = 'DNS'; addr = 'dns'; every = 6000; host = ''; idx = 0; task = $null; sw = $null; t0 = -100000
  s = (New-Object System.Collections.ArrayList)
  up = $null; prev = $null; fails = 0; sent = 0; lost = 0; okc = 0; sum = 0.0; min = 999999.0; max = 0.0; last = -2.0
}

function Build-Luts {
  $th = $THEMES[$S.th]
  $a = @()
  for ($i = 0; $i -lt 48; $i++) { $a += (F (Mix $th.a $th.b ($i / 47.0))) }
  $S.lutA = $a
  if ($S.lutL.Count -eq 0) {
    $l = @()
    for ($i = 0; $i -lt 64; $i++) { $l += (F (LatCol ($i / 63.0 * 250))) }
    $S.lutL = $l
    $h = @()
    for ($i = 0; $i -lt 50; $i++) {
      $f = $i / 49.0
      if ($f -lt 0.5) { $c = Mix $RED $YEL ($f * 2) } else { $c = Mix $YEL $GRN (($f - 0.5) * 2) }
      $h += (F $c)
    }
    $S.lutH = $h
  }
}

# ---------------- events / alerts ----------------
function Evt([string]$text, [string]$kind) {
  [void]$S.ev.Add(@{ t = [DateTime]::Now.ToString('HH:mm:ss'); x = $text; k = $kind })
  if ($S.ev.Count -gt 60) { $S.ev.RemoveAt(0) }
  $S.toast = $text; $S.toastK = $kind; $S.toastUntil = $sw.ElapsedMilliseconds + 4500
}
function Do-Beep {
  if (-not $S.mute) { try { [Console]::Beep(880, 110); [Console]::Beep(620, 150) } catch {} }
}

# ---------------- probes ----------------
function Record($p, [double]$ms) {
  $p.sent = $p.sent + 1
  if ($ms -lt 0) {
    $p.lost = $p.lost + 1; $p.fails = $p.fails + 1
    if ($p.fails -ge 2) { $p.up = $false }
  } else {
    $p.fails = 0; $p.up = $true; $p.okc = $p.okc + 1; $p.sum = $p.sum + $ms
    if ($ms -lt $p.min) { $p.min = $ms }
    if ($ms -gt $p.max) { $p.max = $ms }
  }
  $p.last = $ms
  [void]$p.s.Add($ms)
  if ($p.s.Count -gt 150) { $p.s.RemoveAt(0) }
}
function Probe-Step($p, $now) {
  if ($p.task -ne $null) {
    if ($p.task.IsCompleted) {
      $ms = -1.0
      if ($p.task.Status -eq 'RanToCompletion') {
        $r = $p.task.Result
        if ($r.Status -eq 'Success') { $ms = [double]$r.RoundtripTime }
      }
      $p.task = $null
      Record $p $ms
    }
    return
  }
  if ($p.addr -and (($now - $p.t0) -ge $p.every)) {
    $p.t0 = $now
    try { $p.task = $p.ping.SendPingAsync([string]$p.addr, 1200) } catch { $p.task = $null; Record $p -1.0 }
  }
}
function Dns-Step($now) {
  $d = $DNSP
  if ($d.task -ne $null) {
    $el = $d.sw.ElapsedMilliseconds
    if ($d.task.IsCompleted) {
      $ms = -1.0
      if ($d.task.Status -eq 'RanToCompletion') { $ms = [double]$el }
      $d.task = $null
      Record $d $ms
    } elseif ($el -gt 3500) {
      $d.task = $null
      Record $d -1.0
    }
    return
  }
  if (($now - $d.t0) -ge $d.every) {
    $d.t0 = $now
    $h1 = $DNSHOSTS[$d.idx % $DNSHOSTS.Count]
    $d.idx = $d.idx + 1
    $d.host = $h1
    try {
      $d.sw = [System.Diagnostics.Stopwatch]::StartNew()
      $d.task = [System.Net.Dns]::GetHostAddressesAsync($h1)
    } catch { $d.task = $null; Record $d -1.0 }
  }
}

# ---------------- network adapter ----------------
function Pick-Nic {
  $cand = $null
  $inet = [System.Net.Sockets.AddressFamily]::InterNetwork
  foreach ($n in [System.Net.NetworkInformation.NetworkInterface]::GetAllNetworkInterfaces()) {
    if ($n.OperationalStatus -ne [System.Net.NetworkInformation.OperationalStatus]::Up) { continue }
    $ty = $n.NetworkInterfaceType.ToString()
    if ($ty -eq 'Loopback' -or $ty -eq 'Tunnel') { continue }
    if ($n.Description -match 'Virtual|VMware|Hyper-V|TAP|Pseudo|Bluetooth|VPN') { continue }
    $ipp = $n.GetIPProperties()
    $gwa = $null
    foreach ($ga in $ipp.GatewayAddresses) {
      if ($ga.Address.AddressFamily -eq $inet -and $ga.Address.ToString() -ne '0.0.0.0') { $gwa = $ga.Address.ToString(); break }
    }
    if (-not $gwa) { continue }
    $ip4 = ''
    foreach ($ua in $ipp.UnicastAddresses) {
      if ($ua.Address.AddressFamily -eq $inet) { $ip4 = $ua.Address.ToString(); break }
    }
    $dns = @()
    foreach ($da in $ipp.DnsAddresses) {
      if ($da.AddressFamily -eq $inet) { $dns += $da.ToString() }
    }
    $mac = ($n.GetPhysicalAddress().ToString() -replace '(.{2})(?!$)', '${1}-')
    $kind = 'Ethernet'
    if ($ty -eq 'Wireless80211') { $kind = 'Wi-Fi' } elseif ($ty -ne 'Ethernet') { $kind = $ty }
    $cand = @{ nic = $n; name = $n.Name; desc = $n.Description; kind = $kind; ip = $ip4; gw = $gwa; dns = $dns; mac = $mac; speed = [double]$n.Speed; wifi = ($ty -eq 'Wireless80211') }
    break
  }
  return $cand
}
function Nic-Step($now) {
  if (($now - $S.nicT) -lt 3000) { return }
  $S.nicT = $now
  $info = Pick-Nic
  if ($info -eq $null) {
    if ($S.nic) { Evt 'Network adapter lost' 'bad' }
    $S.nic = $null; $S.info = $null; $PG.addr = $null
    return
  }
  if ((-not $S.info) -or ($S.info.name -ne $info.name)) {
    Evt ('Connected via ' + $info.kind + ' (' + $info.ip + ')') 'info'
    $S.rx0 = $null; $S.bwT = -1; $S.ssid = ''; $S.sig = -1; $S.wifiT = -100000
  }
  $S.nic = $info.nic; $S.info = $info; $PG.addr = $info.gw
}
function Bw-Step($now) {
  if (-not $S.nic) { return }
  if (($now - $S.bwT) -lt 500) { return }
  $st = $S.nic.GetIPv4Statistics()
  $rx = [double]$st.BytesReceived; $tx = [double]$st.BytesSent
  if ($S.rx0 -eq $null) {
    $S.rx0 = $rx; $S.tx0 = $tx; $S.rxL = $rx; $S.txL = $tx; $S.bwT = $now
    return
  }
  $dt = ($now - $S.bwT) / 1000.0
  if ($dt -le 0) { return }
  $dr = [Math]::Max(0.0, ($rx - $S.rxL)) * 8 / $dt
  $du = [Math]::Max(0.0, ($tx - $S.txL)) * 8 / $dt
  $S.dl = $S.dl * 0.4 + $dr * 0.6
  $S.ul = $S.ul * 0.4 + $du * 0.6
  $S.rxL = $rx; $S.txL = $tx; $S.bwT = $now
  if ($S.dl -gt $S.dlPeak) { $S.dlPeak = $S.dl }
  if ($S.ul -gt $S.ulPeak) { $S.ulPeak = $S.ul }
  [void]$S.dls.Add($S.dl); [void]$S.uls.Add($S.ul)
  if ($S.dls.Count -gt 150) { $S.dls.RemoveAt(0) }
  if ($S.uls.Count -gt 150) { $S.uls.RemoveAt(0) }
  $S.rxTot = $rx - $S.rx0; $S.txTot = $tx - $S.tx0
}
function Wifi-Step($now) {
  if ($S.wproc -ne $null) {
    if ($S.wproc.HasExited) {
      $out = $S.wproc.StandardOutput.ReadToEnd()
      $S.wproc = $null
      $m1 = [regex]::Match($out, '(?m)^\s*SSID\s*:\s*(.+?)\s*$')
      if ($m1.Success) { $S.ssid = $m1.Groups[1].Value }
      $m2 = [regex]::Match($out, '(?m)^\s*Signal\s*:\s*(\d+)\s*%')
      if ($m2.Success) { $S.sig = [int]$m2.Groups[1].Value }
    }
    return
  }
  if ($S.info -and $S.info.wifi -and (($now - $S.wifiT) -gt 8000)) {
    $S.wifiT = $now
    try {
      $psi = New-Object System.Diagnostics.ProcessStartInfo
      $psi.FileName = 'netsh.exe'
      $psi.Arguments = 'wlan show interfaces'
      $psi.UseShellExecute = $false
      $psi.RedirectStandardOutput = $true
      $psi.CreateNoWindow = $true
      $S.wproc = [System.Diagnostics.Process]::Start($psi)
    } catch { $S.wproc = $null }
  }
}
function Pub-Step($now) {
  if (-not $USE_PUBLIC_IP) { return }
  if ($S.pubTask -ne $null) {
    if ($S.pubTask.IsCompleted) {
      if ($S.pubTask.Status -eq 'RanToCompletion') {
        try {
          $j = $S.pubTask.Result | ConvertFrom-Json
          if ($j.status -eq 'success') {
            $S.pubIp = [string]$j.query; $S.isp = [string]$j.isp
            $S.loc = ([string]$j.city + ', ' + [string]$j.country)
            $S.pubOk = $now
          }
        } catch {}
      }
      $S.pubTask = $null
    } elseif (($now - $S.pubT) -gt 9000) {
      try { $S.pubWc.CancelAsync() } catch {}
      $S.pubTask = $null
    }
    return
  }
  if ($PI.up -eq $true) {
    $need = (($S.pubOk -lt 0) -and (($now - $S.pubT) -gt 12000)) -or (($S.pubOk -ge 0) -and (($now - $S.pubOk) -gt 300000)) -or $S.pubRefresh
    if ($need) {
      $S.pubRefresh = $false; $S.pubT = $now
      try {
        $S.pubWc = New-Object System.Net.WebClient
        $S.pubTask = $S.pubWc.DownloadStringTaskAsync('http://ip-api.com/json/?fields=status,query,isp,city,country')
      } catch { $S.pubTask = $null }
    }
  }
}

# ---------------- statistics / health ----------------
function Stat-Win($p, [int]$n) {
  $cnt = $p.s.Count
  $st = [Math]::Max(0, $cnt - $n)
  $ok = 0; $sum = 0.0; $lost = 0; $tot = 0; $prv = -1.0; $js = 0.0; $jn = 0; $mn = 999999.0; $mx = 0.0
  for ($i = $st; $i -lt $cnt; $i++) {
    $v = [double]$p.s[$i]
    $tot++
    if ($v -lt 0) { $lost++; $prv = -1.0 }
    else {
      $ok++; $sum += $v
      if ($v -lt $mn) { $mn = $v }
      if ($v -gt $mx) { $mx = $v }
      if ($prv -ge 0) { $js += [Math]::Abs($v - $prv); $jn++ }
      $prv = $v
    }
  }
  $avg = -1.0; if ($ok -gt 0) { $avg = $sum / $ok }
  $jit = 0.0; if ($jn -gt 0) { $jit = $js / $jn }
  $loss = 0.0; if ($tot -gt 0) { $loss = 100.0 * $lost / $tot }
  if ($ok -eq 0) { $mn = 0.0 }
  return @{ avg = $avg; loss = $loss; jit = $jit; min = $mn; max = $mx; n = $tot }
}
function Health-Step {
  $w1 = Stat-Win $PI 40
  $sc = 100.0
  if (-not $S.nic) { $sc = 0.0 }
  else {
    if ($PI.up -eq $false) { $sc -= 55 }
    if ($PG.up -eq $false) { if ($PI.up -eq $false) { $sc -= 30 } else { $sc -= 5 } }
    if ($DNSP.up -eq $false) { $sc -= 12 }
    if ($w1.avg -gt 60) { $sc -= [Math]::Min(20, ($w1.avg - 60) / 5.0) }
    if ($w1.jit -gt 10) { $sc -= [Math]::Min(15, ($w1.jit - 10) * 0.8) }
    $sc -= [Math]::Min(25, $w1.loss * 1.2)
  }
  if ($sc -lt 0) { $sc = 0.0 }
  if ($sc -gt 100) { $sc = 100.0 }
  $S.ht = $sc
  $S.win = $w1
}
function Events-Step($now) {
  if ($PI.up -ne $null -and $PI.up -ne $PI.prev) {
    if ($PI.up -eq $true) {
      if ($PI.prev -eq $false) {
        $dur = ($now - $S.downSince) / 1000.0
        $S.downTotal = $S.downTotal + $dur
        if ($dur -gt $S.downMax) { $S.downMax = $dur }
        $S.downSince = -1
        Evt ('Internet restored after ' + (FmtDur $dur)) 'ok'
        $S.pubRefresh = $true
      } else { Evt 'Internet reachable' 'ok' }
    } else {
      $S.outages = $S.outages + 1; $S.downSince = $now
      Evt 'Internet DOWN' 'bad'
      Do-Beep
    }
    $PI.prev = $PI.up
  }
  if ($PG.up -ne $null -and $PG.up -ne $PG.prev) {
    if ($PG.up -eq $true) { if ($PG.prev -eq $false) { Evt 'Router is back' 'ok' } else { Evt 'Router reachable' 'ok' } }
    else { Evt 'Router unreachable' 'bad' }
    $PG.prev = $PG.up
  }
  if ($DNSP.up -ne $null -and $DNSP.up -ne $DNSP.prev) {
    if ($DNSP.up -eq $true) { if ($DNSP.prev -eq $false) { Evt 'DNS recovered' 'ok' } }
    else { Evt 'DNS lookups failing' 'warn' }
    $DNSP.prev = $DNSP.up
  }
  if ($PI.last -gt 250 -and ($now - $S.spikeT) -gt 15000) {
    $S.spikeT = $now
    Evt ('Latency spike ' + (FmtMs $PI.last)) 'warn'
  }
}
function Tick {
  $now = $sw.ElapsedMilliseconds
  Nic-Step $now
  foreach ($p in @($PG, $PI, $PC)) { Probe-Step $p $now }
  Dns-Step $now
  Bw-Step $now
  Wifi-Step $now
  Pub-Step $now
  Events-Step $now
  Health-Step
}
function Reset-Stats {
  foreach ($p in @($PG, $PI, $PC, $DNSP)) {
    $p.s.Clear(); $p.sent = 0; $p.lost = 0; $p.okc = 0; $p.sum = 0.0; $p.min = 999999.0; $p.max = 0.0; $p.fails = 0
  }
  $S.dls.Clear(); $S.uls.Clear(); $S.dlPeak = 0.0; $S.ulPeak = 0.0
  $S.rx0 = $null; $S.rxTot = 0.0; $S.txTot = 0.0
  $S.outages = 0; $S.downTotal = 0.0; $S.downMax = 0.0; $S.t0 = $sw.ElapsedMilliseconds
  if ($PI.up -eq $false) { $S.downSince = $sw.ElapsedMilliseconds }
  Evt 'Statistics reset' 'info'
}
function Get-State {
  if ($S.paused) { return @{ t = 'PAUSED'; c = $DIM } }
  if (-not $S.nic) { return @{ t = 'OFFLINE'; c = $RED } }
  if ($PI.up -eq $null) { return @{ t = 'CHECKING'; c = $YEL } }
  if ($PI.up -eq $false) {
    if ($PG.up -eq $false) { return @{ t = 'ROUTER DOWN'; c = $RED } }
    return @{ t = 'NO INTERNET'; c = $RED }
  }
  if ($DNSP.up -eq $false) { return @{ t = 'DNS ISSUE'; c = $YEL } }
  if ($S.win.avg -gt 150 -or $S.win.loss -ge 5) { return @{ t = 'UNSTABLE'; c = $YEL } }
  return @{ t = 'ONLINE'; c = $GRN }
}
function Get-Diag {
  $wv = $S.win
  if (-not $S.nic) { return @{ c = $eRED; d = 'No active network adapter'; tip = 'Connect to Wi-Fi or plug in the Ethernet cable.' } }
  if ($PI.up -eq $false -and $PG.up -eq $false) { return @{ c = $eRED; d = 'Router unreachable'; tip = 'Check Wi-Fi signal or cable, then reboot the router.' } }
  if ($PI.up -eq $false) { return @{ c = $eRED; d = 'Router OK, but the internet is down'; tip = 'Upstream problem: restart the ONU/modem or call your ISP.' } }
  if ($PI.up -eq $null) { return @{ c = $eYEL; d = 'Collecting data...'; tip = 'Probing gateway, internet and DNS.' } }
  if ($DNSP.up -eq $false) { return @{ c = $eYEL; d = 'Internet OK, but DNS is failing'; tip = 'Switch DNS to 1.1.1.1 or 8.8.8.8 in the adapter settings.' } }
  if ($wv.loss -ge 5 -or $wv.jit -ge 30) { return @{ c = $eYEL; d = 'Unstable connection'; tip = 'Packet loss or jitter: Wi-Fi interference? Try a cable.' } }
  if ($wv.avg -gt 150) { return @{ c = $eYEL; d = 'High latency'; tip = 'A heavy download or a distant route may cause lag.' } }
  return @{ c = $eGRN; d = 'All systems nominal'; tip = 'Stable for video calls, streaming and gaming.' }
}
function StC($p) {
  if ($p.up -eq $true) { if ($p.last -gt 150) { return $eYEL } else { return $eGRN } }
  elseif ($p.up -eq $false) { return $eRED }
  else { return $eDIM }
}
function StBg($p) {
  if ($p.up -eq $true) { if ($p.last -gt 150) { return $bYEL } else { return $bGRN } }
  elseif ($p.up -eq $false) { return $bRED }
  else { return $bDIM }
}
function StTxt($p) {
  if ($p.last -ge 0) { return (FmtMs $p.last) }
  elseif ($p.last -eq -1) { return 'timeout' }
  else { return '...' }
}

# ---------------- drawing primitives ----------------
function Spark($list, [int]$wd) {
  $sb = New-Object System.Text.StringBuilder
  $cnt = $list.Count
  $start = [Math]::Max(0, $cnt - $wd)
  $mx = 50.0
  for ($i = $start; $i -lt $cnt; $i++) { if ($list[$i] -gt $mx) { $mx = [double]$list[$i] } }
  $padn = $wd - ($cnt - $start)
  if ($padn -gt 0) { [void]$sb.Append($eDIM2); [void]$sb.Append((Rep $G.mid $padn)) }
  $lut = $S.lutL
  for ($i = $start; $i -lt $cnt; $i++) {
    $v = [double]$list[$i]
    if ($v -lt 0) { [void]$sb.Append($eRED + $G.cross) }
    else {
      $lv = [int][Math]::Floor($v / $mx * 7.99)
      $ci = [int][Math]::Floor($v / 250.0 * 63); if ($ci -gt 63) { $ci = 63 }
      [void]$sb.Append($lut[$ci] + $SPK[$lv])
    }
  }
  [void]$sb.Append($RST)
  return $sb.ToString()
}
function SparkB($list, [int]$wd, [double]$mxMin) {
  $sb = New-Object System.Text.StringBuilder
  $cnt = $list.Count
  $start = [Math]::Max(0, $cnt - $wd)
  $mx = $mxMin
  for ($i = $start; $i -lt $cnt; $i++) { if ($list[$i] -gt $mx) { $mx = [double]$list[$i] } }
  $padn = $wd - ($cnt - $start)
  if ($padn -gt 0) { [void]$sb.Append($eDIM2); [void]$sb.Append((Rep $G.mid $padn)) }
  $lut = $S.lutA
  for ($i = $start; $i -lt $cnt; $i++) {
    $v = [double]$list[$i]
    $lv = [int][Math]::Floor($v / $mx * 7.99); if ($lv -gt 7) { $lv = 7 }
    $ci = [int][Math]::Floor($lv / 7.0 * 47)
    [void]$sb.Append($lut[$ci] + $SPK[$lv])
  }
  [void]$sb.Append($RST)
  return $sb.ToString()
}
function ABar([double]$frac, [int]$wd) {
  if ($frac -lt 0) { $frac = 0 }
  if ($frac -gt 1) { $frac = 1 }
  $fill = [int][Math]::Round($frac * $wd)
  $sb = New-Object System.Text.StringBuilder
  for ($i = 0; $i -lt $wd; $i++) {
    if ($i -lt $fill) {
      $ci = [int][Math]::Floor($i / [Math]::Max(1.0, $wd - 1.0) * 47)
      [void]$sb.Append($S.lutA[$ci] + $G.full)
    } else { [void]$sb.Append($eDIM2 + $G.light) }
  }
  [void]$sb.Append($RST)
  return $sb.ToString()
}
function HBar([double]$frac, [int]$wd) {
  if ($frac -lt 0) { $frac = 0 }
  if ($frac -gt 1) { $frac = 1 }
  $fill = [int][Math]::Round($frac * $wd)
  $sb = New-Object System.Text.StringBuilder
  for ($i = 0; $i -lt $wd; $i++) {
    if ($i -lt $fill) {
      $ci = [int][Math]::Floor($i / [Math]::Max(1.0, $wd - 1.0) * 49)
      [void]$sb.Append($S.lutH[$ci] + $G.full)
    } else { [void]$sb.Append($eDIM2 + $G.light) }
  }
  [void]$sb.Append($RST)
  return $sb.ToString()
}
function Card([string]$title, $body, [int]$w, [int]$h, [string]$bc, [string]$tc) {
  $o = New-Object System.Collections.ArrayList
  $k = $w - $title.Length - 5
  if ($k -lt 0) { $k = 0 }
  [void]$o.Add($bc + $G.tl + $G.hz + ' ' + $tc + $title + ' ' + $bc + (Rep $G.hz $k) + $G.tr + $RST)
  $inner = $w - 4
  $edge = $bc + $G.vt + $RST
  for ($i = 0; $i -lt ($h - 2); $i++) {
    $line = ''
    if ($i -lt $body.Count) { $line = [string]$body[$i] }
    [void]$o.Add($edge + ' ' + (Pad $line $inner) + ' ' + $edge)
  }
  [void]$o.Add($bc + $G.bl + (Rep $G.hz ($w - 2)) + $G.br + $RST)
  return $o
}
function Join2($a, $b, [int]$gap) {
  $o = New-Object System.Collections.ArrayList
  $n = [Math]::Max($a.Count, $b.Count)
  for ($i = 0; $i -lt $n; $i++) {
    $x = ''; if ($i -lt $a.Count) { $x = $a[$i] }
    $y = ''; if ($i -lt $b.Count) { $y = $b[$i] }
    [void]$o.Add($x + (' ' * $gap) + $y)
  }
  return $o
}
function KV([string]$k, [string]$v) { return ($eDIM + (Pad $k 9) + $RST + $v + $RST) }
function Chip([string]$txt, [string]$bg) { return ($bg + $eINK + ' ' + $txt + ' ' + $RST) }

# ---------------- animated topology ----------------
function Link-Str($p, [int]$ll, [double]$t) {
  $sb = New-Object System.Text.StringBuilder
  $broken = (($p.up -eq $false) -or (-not $S.nic))
  if ($broken) {
    $mid = [int][Math]::Floor($ll / 2)
    $blink = ([int][Math]::Floor($t * 3)) % 2
    for ($i = 0; $i -lt $ll; $i++) {
      if ($i -eq $mid) {
        if ($blink -eq 0) { [void]$sb.Append($eRED + 'X') } else { [void]$sb.Append($eDIM2 + 'x') }
      } elseif (($i % 2) -eq 0) { [void]$sb.Append($eRED + $G.dash) }
      else { [void]$sb.Append(' ') }
    }
  } else {
    $col = StC $p
    $spd = 15
    if ($p.last -gt 40) { $spd = 10 }
    if ($p.last -gt 120) { $spd = 5 }
    $ch = New-Object 'string[]' $ll
    $cl = New-Object 'string[]' $ll
    for ($i = 0; $i -lt $ll; $i++) { $ch[$i] = $G.dh; $cl[$i] = $col }
    for ($k = 0; $k -lt 2; $k++) {
      $q = ([int][Math]::Floor($t * $spd * 0.6 + $k * $ll / 2.0)) % $ll
      $pos = $ll - 1 - $q
      $ch[$pos] = $G.sm; $cl[$pos] = $eDIM
    }
    for ($k = 0; $k -lt 3; $k++) {
      $pos = ([int][Math]::Floor($t * $spd + $k * $ll / 3.0)) % $ll
      $ch[$pos] = $G.dot; $cl[$pos] = $eWHT
    }
    for ($i = 0; $i -lt $ll; $i++) { [void]$sb.Append($cl[$i] + $ch[$i]) }
  }
  [void]$sb.Append($RST)
  return $sb.ToString()
}
function Topo-Lines([int]$iw, [double]$t) {
  $nw = 12
  $ll = [int][Math]::Floor(($iw - 4 * $nw) / 3)
  if ($ll -lt 4) { $ll = 4 }
  $tot = 4 * $nw + 3 * $ll
  $lp = [int][Math]::Floor(($iw - $tot) / 2)
  if ($lp -lt 0) { $lp = 0 }
  $names = @('DEVICE', 'ROUTER', 'INTERNET', 'DNS')
  $ec = @($eGRN, (StC $PG), (StC $PI), (StC $DNSP))
  if (-not $S.nic) { $ec[0] = $eRED }
  $sub1 = @('-', '-', $T_INET, 'lookup')
  $sub2 = @('offline', (StTxt $PG), (StTxt $PI), (StTxt $DNSP))
  $subc = @($eDIM, (StC $PG), (StC $PI), (StC $DNSP))
  if ($S.info) { $sub1[0] = $S.info.ip; $sub1[1] = $S.info.gw; $sub2[0] = $S.info.kind; $subc[0] = $eWHT }
  if ($DNSP.host) { $sub1[3] = $DNSP.host }
  $links = @((Link-Str $PG $ll $t), (Link-Str $PI $ll $t), (Link-Str $DNSP $ll $t))
  $r0 = ''; $r1 = ''; $r2 = ''; $r3 = ''; $r4 = ''
  for ($i = 0; $i -lt 4; $i++) {
    $e = $ec[$i]
    $r0 += $e + $G.tl + (Rep $G.hz 10) + $G.tr + $RST
    $r1 += $e + $G.vt + $RST + $BOLD + $eWHT + (Ctr ($names[$i]) 10) + $RST + $e + $G.vt + $RST
    $r2 += $e + $G.bl + (Rep $G.hz 10) + $G.br + $RST
    $r3 += $eDIM + (Ctr (Trunc ($sub1[$i]) 12) 12) + $RST
    $r4 += $subc[$i] + (Ctr (Trunc ($sub2[$i]) 12) 12) + $RST
    if ($i -lt 3) {
      $r0 += (Spc $ll); $r1 += $links[$i]; $r2 += (Spc $ll); $r3 += (Spc $ll); $r4 += (Spc $ll)
    }
  }
  $pre = Spc $lp
  return @(($pre + $r0), ($pre + $r1), ($pre + $r2), ($pre + $r3), ($pre + $r4))
}

# ---------------- cards ----------------
function Card-Topo([int]$w, [double]$t, [string]$bc, [string]$tc) {
  $lines = Topo-Lines ($w - 4) $t
  return (Card 'LIVE PATH' $lines $w 7 $bc $tc)
}
function Card-Lat([int]$w, [int]$h, [string]$bc, [string]$tc) {
  $iw = $w - 4
  $sw1 = $iw - 9 - 10
  if ($sw1 -lt 8) { $sw1 = 8 }
  $body = New-Object System.Collections.ArrayList
  foreach ($p in @($PG, $PI, $PC)) {
    $val = $eDIM + '...'
    if ($p.last -ge 0) {
      $ci = [int][Math]::Min(63, [Math]::Floor($p.last / 250.0 * 63))
      $val = $S.lutL[$ci] + (FmtMs $p.last)
    } elseif ($p.last -eq -1) { $val = $eRED + 'timeout' }
    if (-not $p.addr) { $val = $eDIM + 'n/a' }
    [void]$body.Add($eDIM + (Pad $p.name 9) + $RST + (Spark $p.s $sw1) + ' ' + $val + $RST)
  }
  $wv = $S.win
  [void]$body.Add('')
  if ($wv.avg -ge 0) {
    [void]$body.Add($eDIM + 'avg ' + $eWHT + [int][Math]::Round($wv.avg) + $eDIM + '   min ' + $eWHT + [int][Math]::Round($wv.min) + $eDIM + '   max ' + $eWHT + [int][Math]::Round($wv.max) + $eDIM + '   jitter ' + $eWHT + [Math]::Round($wv.jit, 1) + $eDIM + ' ms' + $RST)
  } else { [void]$body.Add($eDIM + 'waiting for replies...' + $RST) }
  $lc = [int][Math]::Min(49, [Math]::Floor((1 - [Math]::Min(1, $wv.loss / 20.0)) * 49))
  [void]$body.Add($eDIM + (Pad 'Loss' 9) + $RST + $S.lutH[$lc] + [Math]::Round($wv.loss, 1) + '%' + $eDIM + '   (' + $PI.lost + ' of ' + $PI.sent + ' probes)' + $RST)
  $dt = $eDIM + '...'
  if ($DNSP.last -ge 0) { $dt = $eGRN + 'OK   ' + (FmtMs $DNSP.last) } elseif ($DNSP.last -eq -1) { $dt = $eRED + 'FAIL' }
  [void]$body.Add($eDIM + (Pad 'DNS' 9) + $RST + $eWHT + $DNSP.host + '   ' + $dt + $RST)
  return (Card 'LATENCY' $body $w $h $bc $tc)
}
function Card-Net([int]$w, [int]$h, [string]$bc, [string]$tc) {
  $iw = $w - 4
  $vw = $iw - 9
  $body = New-Object System.Collections.ArrayList
  $inf = $S.info
  if ($inf) {
    [void]$body.Add((KV 'Adapter' ($eWHT + (Trunc ($inf.kind + '  ' + $inf.desc) $vw))))
    [void]$body.Add((KV 'IPv4' ($eWHT + $inf.ip + $eDIM + '   MAC ' + $eWHT + $inf.mac)))
    [void]$body.Add((KV 'Gateway' ($eWHT + $inf.gw)))
    [void]$body.Add((KV 'DNS' ($eWHT + (Trunc ($inf.dns -join '  ') $vw))))
    $lk = $eWHT + (FmtRate $inf.speed)
    if ($inf.wifi) {
      $lk += $eDIM + '   ' + $eWHT + $S.ssid + ' '
      if ($S.sig -ge 0) {
        $nb = [int][Math]::Ceiling($S.sig / 25.0)
        $bc2 = $S.lutH[[int][Math]::Min(49, $S.sig / 100.0 * 49)]
        $bars = @([string][char]0x2582, [string][char]0x2584, [string][char]0x2586, [string][char]0x2588)
        for ($j = 0; $j -lt 4; $j++) {
          if ($j -lt $nb) { $lk += $bc2 + $bars[$j] } else { $lk += $eDIM2 + $bars[$j] }
        }
        $lk += ' ' + $bc2 + $S.sig + '%'
      }
    }
    [void]$body.Add((KV 'Link' $lk))
    if ($USE_PUBLIC_IP) {
      if ($S.pubIp) {
        [void]$body.Add((KV 'Public' ($eWHT + $S.pubIp)))
        [void]$body.Add((KV 'ISP' ($eWHT + (Trunc ($S.isp + '  -  ' + $S.loc) $vw))))
      } else {
        [void]$body.Add((KV 'Public' ($eDIM + 'resolving...')))
      }
    }
  } else {
    [void]$body.Add($eRED + 'No active adapter with a gateway was found.')
    [void]$body.Add($eDIM + 'Connect to Wi-Fi or plug in a cable.')
  }
  return (Card 'NETWORK' $body $w $h $bc $tc)
}
function Card-Bw([int]$w, [int]$h, [string]$bc, [string]$tc) {
  $iw = $w - 4
  $body = New-Object System.Collections.ArrayList
  $sc1 = [Math]::Max(5e6, $S.dlPeak * 1.15)
  $sc2 = [Math]::Max(1e6, $S.ulPeak * 1.15)
  [void]$body.Add($eGRN + $G.dn + ' ' + $eWHT + (Pad 'Download' 10) + $BOLD + (Pad (FmtRate $S.dl) 13) + $RST + $eDIM + 'peak ' + (FmtRate $S.dlPeak) + $RST)
  [void]$body.Add((ABar ($S.dl / $sc1) $iw))
  [void]$body.Add((SparkB $S.dls $iw 1e6))
  [void]$body.Add($eYEL + $G.up + ' ' + $eWHT + (Pad 'Upload' 10) + $BOLD + (Pad (FmtRate $S.ul) 13) + $RST + $eDIM + 'peak ' + (FmtRate $S.ulPeak) + $RST)
  [void]$body.Add((ABar ($S.ul / $sc2) $iw))
  [void]$body.Add((SparkB $S.uls $iw 5e5))
  return (Card 'BANDWIDTH' $body $w $h $bc $tc)
}
function Card-Health([int]$w, [int]$h, [string]$bc, [string]$tc) {
  $iw = $w - 4
  $body = New-Object System.Collections.ArrayList
  $sc = [int][Math]::Round($S.hd)
  $ci = [int][Math]::Floor([Math]::Min(99, [Math]::Max(0, $sc)) / 100.0 * 49)
  $gc = $S.lutH[$ci]
  $grade = 'F'; $word = 'Critical'
  if ($sc -ge 90) { $grade = 'A+'; $word = 'Excellent' }
  elseif ($sc -ge 80) { $grade = 'A'; $word = 'Great' }
  elseif ($sc -ge 70) { $grade = 'B'; $word = 'Good' }
  elseif ($sc -ge 55) { $grade = 'C'; $word = 'Fair' }
  elseif ($sc -ge 40) { $grade = 'D'; $word = 'Poor' }
  [void]$body.Add($BOLD + $gc + (Pad ([string]$sc) 4) + $RST + $eDIM + '/ 100    ' + $RST + $BOLD + $gc + 'GRADE ' + $grade + $RST + $eDIM + '   ' + $word + $RST)
  [void]$body.Add((HBar ($S.hd / 100.0) $iw))
  [void]$body.Add('')
  $dg = Get-Diag
  [void]$body.Add($dg.c + $G.dot + ' ' + $dg.d + $RST)
  [void]$body.Add($eDIM + $dg.tip + $RST)
  $wv = $S.win
  $qb = $bGRN
  if ($wv.jit -ge 15 -or $wv.loss -ge 2) { $qb = $bYEL }
  if ($wv.loss -ge 10 -or $wv.jit -ge 40) { $qb = $bRED }
  $chips = (Chip 'ROUTER' (StBg $PG)) + ' ' + (Chip 'INTERNET' (StBg $PI)) + ' ' + (Chip 'DNS' (StBg $DNSP)) + ' ' + (Chip 'QUALITY' $qb)
  [void]$body.Add($chips)
  return (Card 'HEALTH' $body $w $h $bc $tc)
}
function Card-Ev([int]$w, [int]$h, [string]$bc, [string]$tc) {
  $body = New-Object System.Collections.ArrayList
  $cnt = $S.ev.Count
  $st = [Math]::Max(0, $cnt - ($h - 2))
  if ($cnt -eq 0) { [void]$body.Add($eDIM + 'No events yet - all quiet.') }
  for ($i = $st; $i -lt $cnt; $i++) {
    $e = $S.ev[$i]
    $c = $eGRN
    if ($e.k -eq 'bad') { $c = $eRED } elseif ($e.k -eq 'warn') { $c = $eYEL } elseif ($e.k -eq 'info') { $c = $S.lutA[0] }
    [void]$body.Add($eDIM + $e.t + '  ' + $c + $G.dot + ' ' + $eWHT + $e.x)
  }
  return (Card 'EVENTS' $body $w $h $bc $tc)
}
function Card-Stats([int]$w, [int]$h, [string]$bc, [string]$tc) {
  $body = New-Object System.Collections.ArrayList
  $now = $sw.ElapsedMilliseconds
  $el = ($now - $S.t0) / 1000.0
  $downNow = 0.0
  if ($PI.up -eq $false -and $S.downSince -ge 0) { $downNow = ($now - $S.downSince) / 1000.0 }
  $av = 100.0
  if ($el -gt 1) { $av = 100.0 * (1.0 - ($S.downTotal + $downNow) / $el) }
  if ($av -lt 0) { $av = 0.0 }
  $ac = $eGRN
  if ($av -lt 99) { $ac = $eYEL }
  if ($av -lt 95) { $ac = $eRED }
  $lossP = 0.0
  if ($PI.sent -gt 0) { $lossP = 100.0 * $PI.lost / $PI.sent }
  [void]$body.Add((KV 'Session' ($eWHT + (FmtDur $el) + $eDIM + '     availability ' + $ac + ('{0:N2}' -f $av) + '%')))
  [void]$body.Add((KV 'Outages' ($eWHT + $S.outages + $eDIM + '   total ' + $eWHT + (FmtDur ($S.downTotal + $downNow)) + $eDIM + '   longest ' + $eWHT + (FmtDur ([Math]::Max($S.downMax, $downNow))))))
  [void]$body.Add((KV 'Probes' ($eWHT + $PI.sent + $eDIM + ' sent   ' + $eWHT + $PI.lost + $eDIM + ' lost  (' + ('{0:N1}' -f $lossP) + '%)')))
  [void]$body.Add((KV 'Traffic' ($eGRN + $G.dn + ' ' + $eWHT + (FmtSize $S.rxTot) + '   ' + $eYEL + $G.up + ' ' + $eWHT + (FmtSize $S.txTot))))
  $snd = 'ON'; if ($S.mute) { $snd = 'OFF' }
  [void]$body.Add((KV 'Theme' ($S.lutA[0] + $THEMES[$S.th].n + $eDIM + '   sound ' + $eWHT + $snd)))
  return (Card 'SESSION' $body $w $h $bc $tc)
}

# ---------------- frame builder ----------------
function Build-Frame([int]$winW, [int]$winH) {
  $t = $sw.ElapsedMilliseconds / 1000.0
  $th = $THEMES[$S.th]
  $ca = $th.a; $cb = $th.b
  $lutA = $S.lutA
  $wide = ($winW -ge 98)
  $W = [Math]::Min($winW - 1, 118)
  if ($W -lt 44) { $W = 44 }
  $margin = [int][Math]::Floor(($winW - 1 - $W) / 2)
  if ($margin -lt 0) { $margin = 0 }
  $L = New-Object System.Collections.ArrayList
  $st = Get-State

  # header line 1: animated title + toast + status chip + clock
  $title = 'N E T K I T   L I V E'
  $tsb = New-Object System.Text.StringBuilder
  [void]$tsb.Append('  ')
  for ($i = 0; $i -lt $title.Length; $i++) {
    $ci = [int][Math]::Floor((([Math]::Sin($t * 1.6 + $i * 0.3) + 1) / 2) * 47)
    [void]$tsb.Append($lutA[$ci]); [void]$tsb.Append($title[$i])
  }
  [void]$tsb.Append($RST)
  $left = $tsb.ToString()
  if ($S.toastUntil -gt $sw.ElapsedMilliseconds) {
    $tcol = $bGRN
    if ($S.toastK -eq 'bad') { $tcol = $bRED } elseif ($S.toastK -eq 'warn') { $tcol = $bYEL } elseif ($S.toastK -eq 'info') { $tcol = (B $ca) }
    $left += '    ' + $tcol + $eINK + ' ' + $G.dot + ' ' + $S.toast + ' ' + $RST
  }
  $pul = 0.72 + 0.28 * [Math]::Sin($t * 4.0)
  $bgc = @([int]($st.c[0] * $pul), [int]($st.c[1] * $pul), [int]($st.c[2] * $pul))
  $chip = (B $bgc) + $BOLD + $eINK + ' ' + $G.dot + ' ' + $st.t + ' ' + $RST
  $right = $chip + '  ' + $eDIM + [DateTime]::Now.ToString('HH:mm:ss') + $RST
  [void]$L.Add((Pad $left ($W - (VLen $right) - 1)) + $right)

  # header line 2: pulse wave (flat red line when the internet is down)
  $ws = New-Object System.Text.StringBuilder
  $flat = (($PI.up -eq $false) -or (-not $S.nic))
  $pos = [int][Math]::Floor($t * 34) % $W
  for ($x = 0; $x -lt $W; $x++) {
    $d = $pos - $x
    if ($d -lt 0) { $d += $W }
    if ($flat) { [void]$ws.Append($eRED + $SPK[0]) }
    elseif ($d -lt 16) {
      $ci = [int][Math]::Floor($x / [Math]::Max(1.0, $W - 1.0) * 47)
      [void]$ws.Append($lutA[$ci] + $SPK[$PULSE[$d]])
    } else { [void]$ws.Append($eDIM2 + $SPK[0]) }
  }
  [void]$ws.Append($RST)
  [void]$L.Add($ws.ToString())

  $bc = F (Mix $DIM2 $ca 0.45)
  $tc = $BOLD + $lutA[0]
  $rem = $winH - 1 - $L.Count - 1

  if ($wide) {
    $lw = [int][Math]::Floor(($W - 2) / 2); $rw = $W - 2 - $lw
    if ($rem -ge 7) { foreach ($x in (Card-Topo $W $t $bc $tc)) { [void]$L.Add($x) }; $rem -= 7 }
    if ($rem -ge 9) {
      $c1 = @(Card-Lat $lw 9 $bc $tc); $c2 = @(Card-Net $rw 9 $bc $tc)
      foreach ($x in (Join2 $c1 $c2 2)) { [void]$L.Add($x) }; $rem -= 9
    }
    if ($rem -ge 8) {
      $c1 = @(Card-Bw $lw 8 $bc $tc); $c2 = @(Card-Health $rw 8 $bc $tc)
      foreach ($x in (Join2 $c1 $c2 2)) { [void]$L.Add($x) }; $rem -= 8
    }
    if ($rem -ge 7) {
      $c1 = @(Card-Ev $lw 7 $bc $tc); $c2 = @(Card-Stats $rw 7 $bc $tc)
      foreach ($x in (Join2 $c1 $c2 2)) { [void]$L.Add($x) }; $rem -= 7
    }
  } else {
    if ($rem -ge 7) { foreach ($x in (Card-Topo $W $t $bc $tc)) { [void]$L.Add($x) }; $rem -= 7 }
    if ($rem -ge 9) { foreach ($x in (Card-Lat $W 9 $bc $tc)) { [void]$L.Add($x) }; $rem -= 9 }
    if ($rem -ge 8) { foreach ($x in (Card-Health $W 8 $bc $tc)) { [void]$L.Add($x) }; $rem -= 8 }
    if ($rem -ge 8) { foreach ($x in (Card-Bw $W 8 $bc $tc)) { [void]$L.Add($x) }; $rem -= 8 }
    if ($rem -ge 9) { foreach ($x in (Card-Net $W 9 $bc $tc)) { [void]$L.Add($x) }; $rem -= 9 }
    if ($rem -ge 7) { foreach ($x in (Card-Ev $W 7 $bc $tc)) { [void]$L.Add($x) }; $rem -= 7 }
  }

  # footer
  $keys = @(@('Q', 'Quit'), @('T', 'Theme'), @('P', 'Pause'), @('M', 'Mute'), @('R', 'Reset'), @('S', 'Snapshot'))
  $fs = '  '
  foreach ($kv in $keys) { $fs += $lutA[0] + '[' + $kv[0] + ']' + $eDIM + ' ' + $kv[1] + '    ' }
  if ($CREDIT) { $fs += $eDIM2 + $G.mid + '  ' + $eDIM + $CREDIT + '    ' }
  $rf = $eDIM2 + ('{0:N0}' -f $S.fps) + ' fps' + $RST
  if ($S.err) { $rf = $eRED + (Trunc $S.err 40) + $RST }
  [void]$L.Add((Pad $fs ($W - (VLen $rf) - 1)) + $rf)

  # reveal animation (cards slide in on start) + output
  $maxShow = $winH - 1
  if ($S.reveal -lt $L.Count) { $maxShow = [Math]::Min($maxShow, $S.reveal) }
  $S.reveal = $S.reveal + 3
  $n = [Math]::Min($L.Count, $maxShow)
  $mg = Spc $margin
  $out = New-Object System.Text.StringBuilder
  for ($i = 0; $i -lt $n; $i++) {
    [void]$out.Append($mg); [void]$out.Append($L[$i]); [void]$out.Append($RST); [void]$out.Append($ESC + '[K')
    if ($i -lt $n - 1) { [void]$out.Append("`n") }
  }
  [void]$out.Append($ESC + '[J')
  return $out.ToString()
}

# ---------------- intro animation ----------------
function Intro([int]$winW, [int]$winH) {
  $word = 'NETKIT'
  $rowsTxt = @()
  for ($r = 0; $r -lt 5; $r++) {
    $parts = @()
    foreach ($ch in $word.ToCharArray()) { $parts += $FONT[[string]$ch][$r] }
    $rowsTxt += ($parts -join '  ')
  }
  $bw = $rowsTxt[0].Length
  $steps = @('Detecting network adapter', 'Probing gateway', 'Resolving DNS', 'Measuring latency', 'Ready')
  $frames = 34
  $spin = @('|', '/', '-', '\')
  [Console]::Write($ESC + '[2J')
  for ($f = 0; $f -le $frames; $f++) {
    $prog = $f / [double]$frames
    $sb = New-Object System.Text.StringBuilder
    [void]$sb.Append($ESC + '[H')
    $top = [int][Math]::Floor(($winH - 12) / 2); if ($top -lt 0) { $top = 0 }
    $lm = [int][Math]::Floor(($winW - $bw) / 2); if ($lm -lt 0) { $lm = 0 }
    for ($i = 0; $i -lt $top; $i++) { [void]$sb.Append($ESC + '[K' + "`n") }
    $rv = [int][Math]::Floor($prog * 1.25 * $bw)
    foreach ($row in $rowsTxt) {
      [void]$sb.Append((Spc $lm))
      for ($x = 0; $x -lt $bw; $x++) {
        if ($x -lt $rv -and $row[$x] -eq '#') {
          $ci = [int][Math]::Floor($x / ($bw - 1.0) * 47)
          [void]$sb.Append($S.lutA[$ci] + $G.full)
        } else { [void]$sb.Append(' ') }
      }
      [void]$sb.Append($RST + $ESC + '[K' + "`n")
    }
    [void]$sb.Append($ESC + '[K' + "`n")
    [void]$sb.Append((Spc $lm) + $eDIM + (Ctr 'N E T W O R K   M O N I T O R' $bw) + $RST + $ESC + '[K' + "`n")
    [void]$sb.Append($ESC + '[K' + "`n")
    [void]$sb.Append((Spc $lm) + (ABar $prog $bw) + $ESC + '[K' + "`n")
    $si = [int][Math]::Min(4, [Math]::Floor($prog * 5))
    [void]$sb.Append((Spc $lm) + $eDIM + (Ctr ($spin[$f % 4] + ' ' + $steps[$si]) $bw) + $RST + $ESC + '[K')
    [void]$sb.Append($ESC + '[J')
    [Console]::Write($sb.ToString())
    Start-Sleep -Milliseconds 36
  }
}

# ---------------- snapshot ----------------
function Save-Snap {
  try {
    $dir = [Environment]::GetFolderPath('Desktop')
    if (-not (Test-Path $dir)) { $dir = $env:TEMP }
    $fn = Join-Path $dir ('NetKit_Snapshot_' + [DateTime]::Now.ToString('yyyyMMdd_HHmmss') + '.txt')
    $wv = $S.win
    $ln = @()
    $ln += 'NetKit Live snapshot - ' + [DateTime]::Now.ToString('yyyy-MM-dd HH:mm:ss')
    $ln += '------------------------------------------------'
    if ($S.info) {
      $ln += 'Adapter   : ' + $S.info.kind + ' - ' + $S.info.desc
      $ln += 'IPv4      : ' + $S.info.ip
      $ln += 'Gateway   : ' + $S.info.gw
      $ln += 'DNS       : ' + ($S.info.dns -join ', ')
      $ln += 'MAC       : ' + $S.info.mac
    }
    if ($S.pubIp) { $ln += 'Public IP : ' + $S.pubIp + ' (' + $S.isp + ', ' + $S.loc + ')' }
    $ln += 'Gateway ping : ' + (StTxt $PG)
    $ln += 'Internet ping: ' + (StTxt $PI) + ' (' + $T_INET + ')'
    $ln += 'Cloud ping   : ' + (StTxt $PC) + ' (' + $T_CLOUD + ')'
    $ln += 'DNS lookup   : ' + (StTxt $DNSP)
    $ln += ('Avg {0} ms, jitter {1} ms, loss {2}%' -f [Math]::Round($wv.avg, 1), [Math]::Round($wv.jit, 1), [Math]::Round($wv.loss, 1))
    $ln += ('Health score: {0}/100' -f [int][Math]::Round($S.ht))
    $ln += 'Outages: ' + $S.outages + ', total downtime ' + (FmtDur $S.downTotal)
    $ln += 'Traffic: down ' + (FmtSize $S.rxTot) + ', up ' + (FmtSize $S.txTot)
    [IO.File]::WriteAllLines($fn, $ln)
    Evt 'Snapshot saved to Desktop' 'ok'
  } catch { Evt 'Snapshot failed' 'bad' }
}

# ---------------- main ----------------
$exitCode = 0
try {
  [Console]::CursorVisible = $false
  [Console]::Write($ESC + '[?1049h' + $ESC + '[?25l')
  Build-Luts
  Intro ([Console]::WindowWidth) ([Console]::WindowHeight)
  [Console]::Write($ESC + '[2J' + $ESC + '[3J' + $ESC + '[H')
  $S.t0 = $sw.ElapsedMilliseconds
  $lastW = 0; $lastH = 0
  while (-not $S.quit) {
    $f0 = $sw.ElapsedMilliseconds
    while ([Console]::KeyAvailable) {
      $k = [Console]::ReadKey($true)
      switch ($k.Key.ToString()) {
        'Q' { $S.quit = $true }
        'Escape' { $S.quit = $true }
        'T' { $S.th = ($S.th + 1) % $THEMES.Count; Build-Luts; Evt ('Theme: ' + $THEMES[$S.th].n) 'info' }
        'P' { $S.paused = -not $S.paused }
        'M' { $S.mute = -not $S.mute }
        'R' { Reset-Stats }
        'S' { Save-Snap }
      }
    }
    if ($S.quit) { break }
    try {
      if (-not $S.paused) { Tick }
      $S.hd = $S.hd + ($S.ht - $S.hd) * 0.12
      $cw = [Console]::WindowWidth; $ch2 = [Console]::WindowHeight
      if ($cw -ne $lastW -or $ch2 -ne $lastH) { [Console]::Write($ESC + '[2J'); $lastW = $cw; $lastH = $ch2; $S.reveal = 0 }
      [Console]::Write($ESC + '[H' + (Build-Frame $cw $ch2))
      $S.err = ''
    } catch { $S.err = $_.Exception.Message }
    $el = $sw.ElapsedMilliseconds - $f0
    if ($el -gt 0) { $S.fps = $S.fps * 0.9 + (1000.0 / [Math]::Max($el, $FRAME_MS)) * 0.1 }
    $slp = $FRAME_MS - $el
    if ($slp -gt 4) { Start-Sleep -Milliseconds ([int]$slp) }
  }
} catch {
  $exitCode = 1
  [Console]::Write($ESC + '[?1049l' + $RST + $ESC + '[?25h' + $ESC + '[2J' + $ESC + '[H')
  [Console]::WriteLine('NetKit error: ' + $_.Exception.Message)
  [Console]::WriteLine('Line: ' + $_.InvocationInfo.ScriptLineNumber)
} finally {
  [Console]::Write($ESC + '[?1049l')
  try { [Console]::CursorVisible = $true } catch {}
  if ($exitCode -eq 0) {
    [Console]::Write($RST + $ESC + '[?25h' + $ESC + '[2J' + $ESC + '[H')
    $elapsed = ($sw.ElapsedMilliseconds - $S.t0) / 1000.0
    [Console]::WriteLine('')
    [Console]::WriteLine($S.lutA[0] + '  NetKit Live closed.' + $RST)
    [Console]::WriteLine($eDIM + '  Session ' + (FmtDur $elapsed) + '   outages ' + $S.outages + '   downtime ' + (FmtDur $S.downTotal) + $RST)
    [Console]::WriteLine('')
  }
}
exit $exitCode
