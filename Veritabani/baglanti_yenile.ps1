# Var olan patiagi veritabanına siteyi yeniden bağlar. HİÇBİR KAYIT SİLİNMEZ.
# Yalnızca patiagi_web kullanıcısına yeni bir rastgele parola verir ve bunu "dotnet user-secrets" içine yazar.
param(
    [string]$Sunucu = 'localhost',
    [int]$Port = 5432,
    [string]$PsqlYolu = 'C:\Program Files\PostgreSQL\17\bin\psql.exe'
)
$ErrorActionPreference = 'Stop'

if (-not (Test-Path $PsqlYolu)) { throw "psql bulunamadı: $PsqlYolu" }

try {
    if (-not $env:PGPASSWORD) {
        $gizli = Read-Host 'PostgreSQL (postgres) parolan' -AsSecureString
        $env:PGPASSWORD = (New-Object Management.Automation.PSCredential 'postgres', $gizli).GetNetworkCredential().Password
    }
    $env:PGCLIENTENCODING = 'UTF8'
    $ortak = @('-X', '-q', '-w', '-h', $Sunucu, '-p', $Port, '-v', 'ON_ERROR_STOP=1')

    # Kurulum yarım kalmışsa hiçbir şeyi değiştirmeden dur.
    $durum = & $PsqlYolu @ortak -U postgres -d postgres -At -c "SELECT (SELECT count(*) FROM pg_database WHERE datname = 'patiagi') || '-' || (SELECT count(*) FROM pg_roles WHERE rolname = 'patiagi_web')"
    if ($LASTEXITCODE -ne 0) { throw 'PostgreSQL bağlantısı kurulamadı, yukarıdaki hataya bakın.' }
    if ($durum -ne '1-1') { throw "Kurulum yarım kalmış (veritabanı-kullanıcı: $durum). Hiçbir şey değiştirilmedi." }

    $bayt = New-Object byte[] 24
    [Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($bayt)
    $webSifre = ($bayt | ForEach-Object { $_.ToString('x2') }) -join ''

    # Parola komut satırında görünmesin diye ortam değişkeniyle verilir.
    $env:PATIAGI_WEB_SIFRE = $webSifre
    @('\getenv web_sifre PATIAGI_WEB_SIFRE', "ALTER ROLE patiagi_web PASSWORD :'web_sifre';") |
        & $PsqlYolu @ortak -U postgres -d postgres -f -
    if ($LASTEXITCODE -ne 0) { throw 'Web kullanıcısının parolası değiştirilemedi.' }

    $baglanti = "Host=$Sunucu;Port=$Port;Database=patiagi;Username=patiagi_web;Password=$webSifre"
    dotnet user-secrets set 'ConnectionStrings:PatiAgi' $baglanti --project "$PSScriptRoot\..\PatiAgi" | Out-Null
    if ($LASTEXITCODE -ne 0) { throw 'Bağlantı bilgisi kaydedilemedi.' }

    # Sitenin kullanacağı hesapla dene.
    $env:PGPASSWORD = $webSifre
    & $PsqlYolu @ortak -U patiagi_web -d patiagi -At -c 'SELECT 1' | Out-Null
    if ($LASTEXITCODE -ne 0) { throw 'Kaydedildi ama patiagi_web ile bağlanılamadı, yukarıdaki hataya bakın.' }

    Write-Host 'Tamam. Site veritabanına bağlandı, kayıtlara dokunulmadı.' -ForegroundColor Green
}
finally {
    Remove-Item Env:PGPASSWORD, Env:PATIAGI_WEB_SIFRE -ErrorAction SilentlyContinue
}
