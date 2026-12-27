# Pati Ağı veritabanını kurar ve siteyi ona bağlar.
#   .\kur.ps1             ilk kurulum
#   .\kur.ps1 -Sifirla    veritabanını ve içindeki TÜM kayıtları silip yeniden kurar
param(
    [switch]$Sifirla,
    [string]$Sunucu = 'localhost',
    [int]$Port = 5432,
    [string]$PsqlYolu = 'C:\Program Files\PostgreSQL\17\bin\psql.exe'
)
$ErrorActionPreference = 'Stop'

if (-not (Test-Path $PsqlYolu)) { throw "psql bulunamadı: $PsqlYolu. Önce PostgreSQL 17'yi kurun." }

function Calistir([string]$Veritabani, [string[]]$Secenekler) {
    & $PsqlYolu -X -q -w -h $Sunucu -p $Port -U postgres -d $Veritabani -v ON_ERROR_STOP=1 @Secenekler
    if ($LASTEXITCODE -ne 0) { throw 'SQL komutu başarısız oldu, yukarıdaki hataya bakın.' }
}

try {
    if (-not $env:PGPASSWORD) {
        $gizli = Read-Host 'PostgreSQL kurulumunda belirlediğin postgres parolası' -AsSecureString
        $env:PGPASSWORD = (New-Object Management.Automation.PSCredential 'postgres', $gizli).GetNetworkCredential().Password
    }
    $env:PGCLIENTENCODING = 'UTF8'

    $varMi = Calistir 'postgres' @('-At', '-c', "SELECT 1 FROM pg_database WHERE datname = 'patiagi' UNION SELECT 1 FROM pg_roles WHERE rolname LIKE 'patiagi\_%'")
    if ($varMi -and -not $Sifirla) { throw 'patiagi veritabanı zaten var. Silip yeniden kurmak için: .\kur.ps1 -Sifirla' }
    if ($varMi) {
        Calistir 'postgres' @('-c', 'DROP DATABASE IF EXISTS patiagi WITH (FORCE)')
        Calistir 'postgres' @('-c', 'DROP ROLE IF EXISTS patiagi_web, patiagi_uygulama, patiagi_gonullu, patiagi_yonetici, patiagi_sahip')
    }

    # Web kullanıcısına rastgele parola üretilir; hiçbir proje dosyasına yazılmaz.
    $bayt = New-Object byte[] 24
    [Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($bayt)
    $webSifre = ($bayt | ForEach-Object { $_.ToString('x2') }) -join ''
    $env:PATIAGI_WEB_SIFRE = $webSifre

    Calistir 'postgres' @('-f', "$PSScriptRoot\01_veritabani_ve_roller.sql")
    foreach ($dosya in '02_tablolar', '03_fonksiyonlar', '04_prosedurler', '05_viewler', '06_indeksler', '07_yetkiler', '10_uyelik', '12_profil_ve_sifre') {
        Write-Host "  $dosya.sql"
        Calistir 'patiagi' @('-1', '-f', "$PSScriptRoot\$dosya.sql")
    }

    # Eski SQLite sürümündeki kayıtlar (yalnızca bu bilgisayarda, GitHub'a gönderilmez)
    $eski = "$PSScriptRoot\yerel\eski_veriler.sql"
    if (Test-Path $eski) {
        Write-Host '  eski kayıtlar aktarılıyor'
        Calistir 'patiagi' @('-1', '-f', $eski)
    }

    $baglanti = "Host=$Sunucu;Port=$Port;Database=patiagi;Username=patiagi_web;Password=$webSifre"
    dotnet user-secrets set 'ConnectionStrings:PatiAgi' $baglanti --project "$PSScriptRoot\..\PatiAgi" | Out-Null
    if ($LASTEXITCODE -ne 0) { throw 'Bağlantı bilgisi kaydedilemedi.' }

    Write-Host 'Tamam. Admin hesabı için şimdi admin_ekle.ps1 dosyasını çalıştır.' -ForegroundColor Green
}
finally {
    Remove-Item Env:PGPASSWORD, Env:PATIAGI_WEB_SIFRE -ErrorAction SilentlyContinue
}