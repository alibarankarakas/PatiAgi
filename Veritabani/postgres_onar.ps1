# "The database cluster initialisation failed" hatasını giderir.
# Neden: PostgreSQL, "Turkish_Türkiye" yerel ayar adındaki ü harfini kabul etmez. Burada "C" kullanılır;
# Türkçe sıralama, patiagi veritabanında ICU tr-TR ile ayrıca sağlanır.
$ErrorActionPreference = 'Stop'
$kok = 'C:\Program Files\PostgreSQL\17'
$veri = "$kok\data"
$hizmet = 'postgresql-x64-17'

$yonetici = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $yonetici) {
    Start-Process powershell -Verb RunAs -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`""
    return
}

try {
    if (-not (Test-Path "$veri\PG_VERSION")) {
        if (Get-ChildItem $veri -Force -ErrorAction SilentlyContinue) { throw "$veri boş değil. Hiçbir şey silinmedi." }
        Write-Host 'postgres kullanıcısı için bir şifre belirle (yazarken ekranda görünmez, iki kez sorulur):' -ForegroundColor Yellow
        & "$kok\bin\initdb.exe" -D $veri -U postgres -W -A scram-sha-256 -E UTF8 --locale=C
        if ($LASTEXITCODE -ne 0) { throw 'Veritabanı klasörü oluşturulamadı.' }
    }
    if (-not (Get-Service $hizmet -ErrorAction SilentlyContinue)) {
        & "$kok\bin\pg_ctl.exe" register -N $hizmet -U 'NT AUTHORITY\NetworkService' -D $veri -S auto -w
        if ($LASTEXITCODE -ne 0) { throw 'Windows hizmeti oluşturulamadı.' }
    }
    Start-Service $hizmet
    Write-Host 'Tamam, PostgreSQL çalışıyor.' -ForegroundColor Green
}
catch { Write-Host "HATA: $_" -ForegroundColor Red }
Read-Host 'Kapatmak için Enter'