param(
    [string]$Sunucu = 'localhost',
    [int]$Port = 5432,
    [string]$BinYolu = 'C:\Program Files\PostgreSQL\17\bin'
)
$ErrorActionPreference = 'Stop'

try {
    if (-not $env:PGPASSWORD) {
        $gizli = Read-Host 'PostgreSQL (postgres) parolan' -AsSecureString
        $env:PGPASSWORD = (New-Object Management.Automation.PSCredential 'postgres', $gizli).GetNetworkCredential().Password
    }
    $env:PGCLIENTENCODING = 'UTF8'

    New-Item -ItemType Directory -Force "$PSScriptRoot\yerel" | Out-Null
    $yedek = "$PSScriptRoot\yerel\patiagi_$(Get-Date -Format 'yyyy-MM-dd_HHmmss').dump"
    & "$BinYolu\pg_dump.exe" -w -h $Sunucu -p $Port -U postgres -Fc -f $yedek patiagi
    if ($LASTEXITCODE -ne 0) { throw 'Yedek alınamadı, hiçbir şey değiştirilmedi. Yukarıdaki hataya bakın.' }
    Write-Host "Yedek alındı: $yedek"

    & "$BinYolu\psql.exe" -X -q -w -1 -v ON_ERROR_STOP=1 -h $Sunucu -p $Port -U postgres -d patiagi `
        -f "$PSScriptRoot\13_fotograf.sql" -f "$PSScriptRoot\14_yarali_bildirimini_kaldir.sql" -f "$PSScriptRoot\15_nokta_fotografi.sql"
    if ($LASTEXITCODE -ne 0) { throw 'Güncelleme uygulanamadı, veritabanı eski hâlinde kaldı. Yukarıdaki hataya bakın.' }

    Write-Host 'Tamam, veritabanı güncellendi.' -ForegroundColor Green
}
finally {
    Remove-Item Env:PGPASSWORD -ErrorAction SilentlyContinue
}
