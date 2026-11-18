# instalar.ps1 - Pone el "entrenamiento" de Claude Code en una PC nueva.
#
# Uso (desde la carpeta del repo, con VS Code y Claude Code ya instalados):
#   powershell -ExecutionPolicy Bypass -File instalar.ps1
#   powershell -ExecutionPolicy Bypass -File instalar.ps1 -ClonarProyectos
#
# Antes de pisar algo lo copia a ~\.claude\respaldo-entrenamiento-<fecha>\.
# Si el usuario de Windows no se llama "Familiar", corrige las rutas
# C:\Users\Familiar dentro de CLAUDE.md y de las memorias.
#
# -Destino sirve para probarlo en una carpeta cualquiera sin tocar la PC real.
#
# Este archivo es solo ASCII a proposito (PowerShell 5.1 lee mal los acentos).

param(
  [string]$Destino = $HOME,
  [switch]$ClonarProyectos
)
$ErrorActionPreference = 'Stop'
$Repo = $PSScriptRoot
$Destino = (Resolve-Path $Destino).Path.TrimEnd('\')
$C = Join-Path $Destino '.claude'
$Utf8 = New-Object System.Text.UTF8Encoding($false)
$Bak = Join-Path $C ('respaldo-entrenamiento-' + (Get-Date -Format 'yyyyMMdd-HHmmss'))
$HomeViejo = 'C:\Users\Familiar'
$avisos = @()

function Leer($p) { [IO.File]::ReadAllText($p, [Text.Encoding]::UTF8) }
function Escribir($p, $t) {
  $d = Split-Path $p
  if (-not (Test-Path $d)) { New-Item -ItemType Directory -Force $d | Out-Null }
  [IO.File]::WriteAllText($p, $t, $Utf8)
}
function Copiar($src, $dst, [switch]$Mirror) {
  if ($Mirror) { robocopy $src $dst /MIR /NFL /NDL /NJH /NJS /NP | Out-Null }
  else { robocopy $src $dst /E /NFL /NDL /NJH /NJS /NP | Out-Null }
  if ($LASTEXITCODE -ge 8) { throw "robocopy fallo ($LASTEXITCODE) copiando $src" }
}
function Respaldar($p) {
  if (-not (Test-Path $p)) { return }
  $rel = $p.Substring($C.Length).TrimStart('\')
  $dst = Join-Path $Bak $rel
  if ((Get-Item $p).PSIsContainer) {
    Copiar $p $dst
  } else {
    New-Item -ItemType Directory -Force (Split-Path $dst) | Out-Null
    Copy-Item $p $dst -Force
  }
  $script:respaldos++
}
$script:respaldos = 0
# La version publica del repo no trae memorias, aprendizajes ni proyectos: se saltan.
function Hay($rel) { Test-Path (Join-Path $Repo $rel) }
# Claude Code guarda la memoria en projects\<ruta con todo lo que no es letra/numero cambiado por "-">
function Codificar($p) { $p -replace '[^A-Za-z0-9]', '-' }
function AjustarRutas($t) {
  if ($Destino -ieq $HomeViejo) { return $t }
  $barra = $Destino -replace '\\', '/'
  $bash = '/' + $Destino.Substring(0, 1).ToLower() + ($Destino.Substring(2) -replace '\\', '/')
  $t = [regex]::Replace($t, [regex]::Escape($HomeViejo), $Destino.Replace('$', '$$'), 'IgnoreCase')
  $t = [regex]::Replace($t, [regex]::Escape('C:/Users/Familiar'), $barra.Replace('$', '$$'), 'IgnoreCase')
  $t = [regex]::Replace($t, [regex]::Escape('/c/Users/Familiar'), $bash.Replace('$', '$$'), 'IgnoreCase')
  return $t
}

Write-Host "Instalando en $Destino"
New-Item -ItemType Directory -Force $C | Out-Null

# --- 1. CLAUDE.md global ---
$f = Join-Path $C 'CLAUDE.md'
Respaldar $f
Escribir $f (AjustarRutas (Leer (Join-Path $Repo 'claude\CLAUDE.md')))

# --- 2. settings.json: se suman las opciones del repo a las que ya haya ---
$f = Join-Path $C 'settings.json'
$nuevo = Leer (Join-Path $Repo 'claude\settings.json') | ConvertFrom-Json
if (Test-Path $f) {
  Respaldar $f
  $actual = Leer $f | ConvertFrom-Json
  foreach ($p in $nuevo.PSObject.Properties) {
    $actual | Add-Member -NotePropertyName $p.Name -NotePropertyValue $p.Value -Force
  }
} else { $actual = $nuevo }
Escribir $f ($actual | ConvertTo-Json -Depth 20)

# --- 3. Skills ---
$n = 0
$(if (Hay 'skills') { Get-ChildItem (Join-Path $Repo 'skills') -Directory }) | ForEach-Object {
  $dst = Join-Path $C "skills\$($_.Name)"
  $item = Get-Item $dst -ErrorAction SilentlyContinue
  if ($item -and $item.LinkType) {
    # era un enlace (npx skills): se reemplaza por la carpeta real
    Respaldar $dst
    cmd /c rmdir "$dst" | Out-Null
  } elseif ($item) { Respaldar $dst }
  Copiar $_.FullName $dst -Mirror
  $n++
}
Write-Host "Skills: $n"

# --- 4. Memorias ---
$prefViejo = Codificar $HomeViejo
$prefNuevo = Codificar $Destino
$mem = @()
$(if (Hay 'memoria') { Get-ChildItem (Join-Path $Repo 'memoria') -Directory }) | ForEach-Object {
  $nombre = $_.Name
  if ($nombre.ToLower().StartsWith($prefViejo.ToLower())) {
    $pref = $prefNuevo
    if ([char]::IsLower($nombre[0])) { $pref = $pref.Substring(0, 1).ToLower() + $pref.Substring(1) }
    $nombre = $pref + $nombre.Substring($prefViejo.Length)
  } else { $avisos += "La memoria $($_.Name) no empieza con $prefViejo; se copio con el mismo nombre." }
  $dst = Join-Path $C "projects\$nombre\memory"
  if (Test-Path $dst) { Respaldar $dst }
  New-Item -ItemType Directory -Force $dst | Out-Null
  $k = 0
  Get-ChildItem $_.FullName -File -Filter *.md | ForEach-Object {
    Escribir (Join-Path $dst $_.Name) (AjustarRutas (Leer $_.FullName))
    $k++
  }
  $mem += "$nombre ($k)"
}
if ($mem.Count -gt 0) { Write-Host "Memorias: $($mem -join ', ')" } else { Write-Host 'Memorias: este repo no trae (version publica).' }

# --- 5. Aprendizajes -> Desktop\claude code (no pisa los que ya existan) ---
$dApr = Join-Path $Destino 'Desktop\claude code'
New-Item -ItemType Directory -Force $dApr | Out-Null
$copiados = 0; $saltados = 0
$(if (Hay 'aprendizajes') { Get-ChildItem (Join-Path $Repo 'aprendizajes') -File }) | ForEach-Object {
  $dst = Join-Path $dApr $_.Name
  if (Test-Path $dst) { $saltados++ } else { Escribir $dst (AjustarRutas (Leer $_.FullName)); $copiados++ }
}
Write-Host "Aprendizajes: $copiados copiados, $saltados ya estaban (no se tocaron)"

# --- 6. GSAP local ---
$g = Join-Path $Repo 'extras\gsap'
if (Test-Path $g) {
  Copiar $g (Join-Path $Destino 'Desktop\tipicos\gsap')
  Write-Host 'GSAP: Desktop\tipicos\gsap'
}

# --- 7. Proyectos (opcional) ---
if ($ClonarProyectos -and -not (Hay 'proyectos.json')) { $avisos += 'Este repo no trae proyectos.json (version publica): no se clono nada.' }
if ($ClonarProyectos -and (Hay 'proyectos.json')) {
  $old = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
  # que git nunca se quede esperando usuario/clave: si no hay acceso, falla y avisa
  $env:GIT_TERMINAL_PROMPT = '0'; $env:GCM_INTERACTIVE = 'never'
  $hayGh = [bool](Get-Command gh -ErrorAction SilentlyContinue)
  if (-not $hayGh) { $avisos += 'No esta GitHub CLI (gh): los repos privados pueden no clonar. Instalar con: winget install GitHub.cli; gh auth login' }
  foreach ($p in (Leer (Join-Path $Repo 'proyectos.json') | ConvertFrom-Json)) {
    $dst = Join-Path $dApr $p.carpeta
    if (-not $p.repo) { $avisos += "Proyecto $($p.carpeta): no tiene repo remoto, no se puede clonar."; continue }
    if (Test-Path $dst) { Write-Host "  ya estaba: $($p.carpeta)"; continue }
    $url = $p.repo -replace '^git@github\.com:', 'https://github.com/'
    Write-Host "  clonando $($p.carpeta) ($($p.rama))"
    $extra = @('-q'); if ($p.rama) { $extra += @('-b', $p.rama) }
    if ($hayGh) { gh repo clone $url $dst -- @extra 2>&1 | Out-Null }
    else { git clone @extra $url $dst 2>&1 | Out-Null }
    if ($LASTEXITCODE -ne 0) { $avisos += "No se pudo clonar $($p.carpeta) desde $url (rama $($p.rama))." }
  }
  $ErrorActionPreference = $old
}

# --- Resumen ---
Write-Host ''
if ($script:respaldos -gt 0) { Write-Host "Respaldo de lo que habia antes: $Bak" }
if ($Destino -ine $HomeViejo) { Write-Host "Rutas C:\Users\Familiar cambiadas por $Destino en CLAUDE.md, memorias y aprendizajes." }
foreach ($a in $avisos) { Write-Host "AVISO: $a" -ForegroundColor Yellow }
Write-Host ''
Write-Host 'Falta hacer a mano (ver README.md, seccion "Despues de instalar"):' -ForegroundColor Cyan
Write-Host '  1. Cerrar y abrir VS Code, iniciar sesion en Claude Code con la misma cuenta.'
Write-Host '  2. /plugin -> revisar que esten los plugins de plugins.md.'
Write-Host '  3. winget install yt-dlp.yt-dlp yt-dlp.FFmpeg  (para la skill watch)'
Write-Host '  4. Claves de MCP (Stitch) y archivos .local de los proyectos: se llevan aparte.'
