# Üyelik sistemini veritabanına ekler (eklenmemişse) ve seçilen üyeyi admin yapar.
# Admin parolasını unutursan yeniden çalıştırıp yeni parola belirleyebilirsin.
param(
    [string]$EskiEPosta, # verilirse bu üyenin e-postası, yazılan yeni adresle değiştirilir
    [string]$Sunucu = 'localhost',
    [int]$Port = 5432,
    [string]$PsqlYolu = 'C:\Program Files\PostgreSQL\17\bin\psql.exe'
)
$ErrorActionPreference = 'Stop'

function Calistir([string[]]$Secenekler) {
    & $PsqlYolu -X -q -w -h $Sunucu -p $Port -U postgres -d patiagi -v ON_ERROR_STOP=1 @Secenekler
    if ($LASTEXITCODE -ne 0) { throw 'İşlem tamamlanamadı, yukarıdaki hataya bakın.' }
}
function Read-Gizli([string]$Soru) {
    $gizli = Read-Host $Soru -AsSecureString
    (New-Object Management.Automation.PSCredential 'x', $gizli).GetNetworkCredential().Password
}
function ConvertTo-Base64([string]$Metin) { [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($Metin)) }

try {
    $env:PGCLIENTENCODING = 'UTF8'
    [Console]::OutputEncoding = New-Object Text.UTF8Encoding($false) # psql çıktısındaki Türkçe harfler için
    if (-not $env:PGPASSWORD) { $env:PGPASSWORD = Read-Gizli '1) PostgreSQL (postgres) parolan' }

    $varMi = Calistir @('-At', '-c', "SELECT 1 FROM information_schema.columns WHERE table_name = 'gonulluler' AND column_name = 'sifre_ozeti'")
    if (-not $varMi) {
        Calistir @('-1', '-f', "$PSScriptRoot\10_uyelik.sql")
        Write-Host 'Üyelik sistemi veritabanına eklendi.' -ForegroundColor Green
    }

    if (-not $env:PATIAGI_ADMIN_EPOSTA) {
        $env:PATIAGI_ADMIN_EPOSTA = ConvertTo-Base64 (Read-Host '2) Sitede kayıtlı e-postan')
    }
    if (-not $env:PATIAGI_ADMIN_SIFRE) {
        do {
            $sifre = Read-Gizli '3) Siteye girerken kullanacağın YENİ parola (en az 8 karakter)'
            $tamam = $sifre.Length -ge 8 -and $sifre.Length -le 64 -and $sifre -ceq (Read-Gizli '4) Aynı parola, tekrar')
            if (-not $tamam) { Write-Host 'Parola 8-64 karakter olmalı ve iki yazım aynı olmalı. Tekrar dene.' -ForegroundColor Yellow }
        } until ($tamam)
        $env:PATIAGI_ADMIN_SIFRE = ConvertTo-Base64 $sifre
    }
    if ($EskiEPosta) { $env:PATIAGI_ESKI_EPOSTA = ConvertTo-Base64 $EskiEPosta }
    Calistir @('-1', '-f', "$PSScriptRoot\11_admin_yap.sql")
    Write-Host 'Tamam, admin oldun. Sitede "Giriş Yap" ile girebilirsin.' -ForegroundColor Green
}
finally {
    Remove-Item Env:PGPASSWORD, Env:PATIAGI_ADMIN_EPOSTA, Env:PATIAGI_ADMIN_SIFRE, Env:PATIAGI_ESKI_EPOSTA -ErrorAction SilentlyContinue
}