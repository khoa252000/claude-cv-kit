<#
Render a CV HTML file to an A4 PDF on Windows, then verify and lint it. Needs no Python or Node.

Usage (from the kit root):
  powershell -ExecutionPolicy Bypass -File .claude\skills\cv-pdf\scripts\render.ps1 <dir>\cv-1page.html [-Out file.pdf] [-MaxPages 1]

Checks (exit code 1 if any fails):
  - PDF produced, page count <= MaxPages
  - HTML: section headings, an email, no {{placeholders}}
  - House style: no em/en dashes, at most one middle dot per line, no first person, no "such as" /
    "solid foundation" / "References available", plus any phrase listed in banned.txt
  - PDF text layer via pdftotext (ships with Git for Windows): writes <name>.txt, checks it is not empty,
    has an email and the headings in reading order. Skipped with a notice if pdftotext is missing.
Read the .txt for content checks; Read the PDF itself once, before export, for layout.
This file is pure ASCII on purpose (Windows PowerShell 5.1 reads BOM-less files as ANSI).
#>
param(
  [Parameter(Mandatory = $true, Position = 0)][string]$Html,
  [string]$Out,
  [int]$MaxPages = 1
)
$ErrorActionPreference = 'Stop'
$Html = (Resolve-Path $Html).Path
if (-not $Out) { $Out = [IO.Path]::ChangeExtension($Html, '.pdf') }
$Out = [IO.Path]::GetFullPath($Out)
if (Test-Path $Out) { Remove-Item $Out -Force }

# --- render ---------------------------------------------------------------
$candidates = @($env:CHROME,
  "$env:ProgramFiles\Google\Chrome\Application\chrome.exe",
  "${env:ProgramFiles(x86)}\Google\Chrome\Application\chrome.exe",
  "$env:LOCALAPPDATA\Google\Chrome\Application\chrome.exe",
  "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe",
  "$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe") | Where-Object { $_ -and (Test-Path $_) }
if (-not $candidates) { Write-Output 'ERROR: no Chrome or Edge found. Install Chrome or set $env:CHROME.'; exit 1 }

$engine = $null
$url = 'file:///' + ($Html -replace '\\', '/')
foreach ($b in $candidates) {
  $prof = Join-Path $env:TEMP ('cv-pdf-prof-' + [guid]::NewGuid().ToString('N'))
  # Separate profile so it works while the normal browser is open; virtual time lets the Google font load.
  $chromeArgs = @('--headless=new', '--disable-gpu', '--no-first-run', "--user-data-dir=`"$prof`"",
            '--no-pdf-header-footer', '--virtual-time-budget=8000', "--print-to-pdf=`"$Out`"", $url)
  Start-Process -FilePath $b -ArgumentList $chromeArgs -Wait -WindowStyle Hidden | Out-Null
  Remove-Item $prof -Recurse -Force -ErrorAction SilentlyContinue
  if ((Test-Path $Out) -and (Get-Item $Out).Length -gt 0) { $engine = Split-Path $b -Leaf; break }
}
if (-not $engine) { Write-Output 'ERROR: could not produce the PDF.'; exit 1 }

$problems = New-Object System.Collections.Generic.List[string]
$bytes = [IO.File]::ReadAllText($Out, [Text.Encoding]::GetEncoding(28591))
if (-not $bytes.StartsWith('%PDF')) { $problems.Add('output is not a PDF') }
$pages = ([regex]::Matches($bytes, '/Type\s*/Page[^s]')).Count
Write-Output "Engine: $engine"
Write-Output ("PDF:    {0} ({1} KB)" -f $Out, [int]((Get-Item $Out).Length / 1KB))
Write-Output "Pages:  $pages (max $MaxPages)"
if ($pages -gt $MaxPages) { $problems.Add("too long: $pages pages > $MaxPages") }

# --- lint the HTML --------------------------------------------------------
$src = [IO.File]::ReadAllText($Html, (New-Object System.Text.UTF8Encoding($false)))
$body = [regex]::Replace($src, '(?s)<head>.*?</head>', '')
# One "line" per block element, so the middle-dot rule is checked per paragraph/bullet/row.
$blocks = [regex]::Split($body, '(?i)</(p|li|div|h1|h2|header|section)>') |
  ForEach-Object { [Net.WebUtility]::HtmlDecode(([regex]::Replace($_, '<[^>]+>', ' ') -replace '\s+', ' ').Trim()) } |
  Where-Object { $_ -and $_ -notmatch '^(p|li|div|h1|h2|header|section)$' }
$text = $blocks -join "`n"

# English heading or its Vietnamese equivalent (escaped, this file must stay ASCII): Tom tat, Ky nang, Kinh nghiem, Hoc van.
$vi = @{ sum = 'T' + [char]0xF3 + 'm t' + [char]0x1EAF + 't'; ski = 'K' + [char]0x1EF9 + ' n' + [char]0x103 + 'ng'; exp = 'Kinh nghi' + [char]0x1EC7 + 'm'; edu = 'H' + [char]0x1ECD + 'c v' + [char]0x1EA5 + 'n' }
$headings = @("(?:Summary|$($vi.sum))", "(?:Skills|$($vi.ski))", "(?:Experience|$($vi.exp))", "(?:Education|$($vi.edu))")
foreach ($h in $headings) {
  if ($text -notmatch "(?i)\b$h\b") { $problems.Add("section heading '$h' not found") }
}
if ($text -notmatch '[\w.+-]+@[\w-]+\.\w+') { $problems.Add('no email address found') }
$ph = [regex]::Matches($src, '\{\{[^}]*\}\}') | ForEach-Object { $_.Value } | Select-Object -Unique
if ($ph) { $problems.Add('unfilled placeholders: ' + ($ph -join ', ')) }

$emDash = [string][char]0x2014; $enDash = [string][char]0x2013; $dot = [char]0x00B7
if ($text.Contains($emDash) -or $text.Contains($enDash) -or $src.Contains('&mdash;') -or $src.Contains('&ndash;')) {
  $problems.Add('em/en dash found (use " - " for dates, commas or periods in prose)')
}
foreach ($bl in $blocks) {
  $n = ($bl.ToCharArray() | Where-Object { $_ -eq $dot }).Count
  if ($n -gt 1) { $problems.Add("more than one middle dot in: " + $bl.Substring(0, [Math]::Min(60, $bl.Length))) }
}
$banned = [ordered]@{
  '(?i)\bsuch as\b'                 = '"such as"'
  '(?i)solid foundation'            = '"solid foundation"'
  '(?i)references available'        = '"References available"'
  '\bI\b|(?i)\b(my|me)\b'           = 'first person (I/my/me)'
}
foreach ($k in $banned.Keys) {
  $hay = $text
  $m = [regex]::Match($hay, $k)
  if ($m.Success) { $problems.Add("banned: $($banned[$k])") }
}

# Optional personal list: one phrase per line in <skill>/banned.txt (lines starting with # are comments).
$bannedFile = Join-Path (Split-Path $PSScriptRoot -Parent) 'banned.txt'
if (Test-Path $bannedFile) {
  foreach ($line in (Get-Content $bannedFile -Encoding UTF8)) {
    $phrase = $line.Trim()
    if ($phrase -and -not $phrase.StartsWith('#') -and $src.ToLower().Contains($phrase.ToLower())) { $problems.Add("banned (banned.txt): $phrase") }
  }
}

# --- text layer (ATS view) --------------------------------------------------
# pdftotext ships with Git for Windows. It writes <name>.txt next to the PDF.
$pt = $null
$ptCmd = Get-Command pdftotext -ErrorAction SilentlyContinue
if ($ptCmd) { $pt = $ptCmd.Source }
if (-not $pt) {
  $pt = @("$env:ProgramFiles\Git\ucrt64\bin\pdftotext.exe", "$env:ProgramFiles\Git\mingw64\bin\pdftotext.exe",
          "${env:ProgramFiles(x86)}\Git\mingw64\bin\pdftotext.exe") | Where-Object { Test-Path $_ } | Select-Object -First 1
}
$txt = [IO.Path]::ChangeExtension($Out, '.txt')
$textLayer = $false
if ($pt) {
  if (Test-Path $txt) { Remove-Item $txt -Force }
  & $pt -layout -enc UTF-8 $Out $txt | Out-Null
  if ((Test-Path $txt) -and (Get-Item $txt).Length -gt 0) {
    $textLayer = $true
    $pdfText = [IO.File]::ReadAllText($txt, (New-Object System.Text.UTF8Encoding($false)))
    if ($pdfText.Trim().Length -lt 800) { $problems.Add('PDF text layer is almost empty (text may be inside images)') }
    if ($pdfText -notmatch '[\w.+-]+@[\w-]+\.\w+') { $problems.Add('no email address in the PDF text layer') }
    $last = -1
    foreach ($h in $headings) {
      $m = [regex]::Match($pdfText, "(?m)^\s*$h\b")
      if (-not $m.Success) { $problems.Add("heading '$h' missing from the PDF text layer") }
      elseif ($m.Index -lt $last) { $problems.Add("heading '$h' is out of reading order in the PDF text layer") }
      else { $last = $m.Index }
    }
    Write-Output "Text:   $txt"
  }
}
if (-not $textLayer) { Write-Output 'Text:   pdftotext not found, text layer NOT checked (install Git for Windows)' }

if ($problems.Count) { Write-Output 'PROBLEMS:'; $problems | ForEach-Object { Write-Output "  - $_" }; exit 1 }
if ($textLayer) { Write-Output 'OK (review the .txt for content; Read the PDF once, before export, for layout)' }
else { Write-Output 'OK (now Read the PDF to check it visually)' }
exit 0
