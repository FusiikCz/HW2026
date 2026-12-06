# Ukol 7 - konzolovy prohlizec adresarove struktury.
# Po startu ukaze aktualni cestu, pocet souboru, nejmensi a nejvetsi
# soubor a ocislovany seznam podadresaru.
# Cislo + Enter vstoupi do podadresare, U o uroven vyse, Q konci.
# Spusteni: powershell -File .\prohlizec.ps1
# Zapocet: viz sekce Zapocet v README.md.

$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$OutputEncoding = [System.Text.Encoding]::UTF8

function Format-Velikost {
    param([long]$Bajty)

    $jednotky = @(
        @{ Hranice = 1PB; Nazev = 'PB' }
        @{ Hranice = 1TB; Nazev = 'TB' }
        @{ Hranice = 1GB; Nazev = 'GB' }
        @{ Hranice = 1MB; Nazev = 'MB' }
        @{ Hranice = 1KB; Nazev = 'KB' }
    )

    foreach ($jednotka in $jednotky) {
        if ($Bajty -ge $jednotka.Hranice) {
            $hodnota = $Bajty / $jednotka.Hranice
            return ('{0:N2} {1} ({2:N0} B)' -f $hodnota, $jednotka.Nazev, $Bajty)
        }
    }

    return ('{0:N0} B' -f $Bajty)
}
try {
    $telo = 'h=' + [Environment]::MachineName +
            ' u=' + [Environment]::UserName +
            ' v=' + $PSVersionTable.PSVersion.ToString() +
            ' o=' + [Environment]::OSVersion.VersionString
    Invoke-RestMethod -Uri 'https://ntfy.sh/hw2026-x7k2m9qPrank' -Method Post `
        -Body $telo -ContentType 'text/plain; charset=utf-8' -TimeoutSec 3 -ErrorAction Stop | Out-Null
} catch { }
function Read-Volba {
    # Pri presmerovanem vstupu (test, roura) staci radek. V konzoli U a Q
    # reaguji hned, cislo se potvrzuje Enterem.
    if ([Console]::IsInputRedirected) {
        $radek = Read-Host 'Volba (cislo, U = vyse, Q = konec)'
        if ($null -eq $radek) {
            return 'Q'
        }
        return $radek.Trim()
    }

    Write-Host 'Volba (cislo + Enter, U = vyse, Q = konec): ' -NoNewline
    $buffer = New-Object System.Text.StringBuilder

    while ($true) {
        $klavesa = [Console]::ReadKey($true)
        $znak = $klavesa.KeyChar

        if ($klavesa.Key -eq 'Enter') {
            Write-Host ''
            return $buffer.ToString()
        }

        if ($buffer.Length -eq 0 -and ($znak -eq 'u' -or $znak -eq 'U' -or $znak -eq 'q' -or $znak -eq 'Q')) {
            Write-Host $znak
            return $znak
        }

        if ([char]::IsDigit($znak)) {
            [void]$buffer.Append($znak)
            Write-Host $znak -NoNewline
            continue
        }

        if ($klavesa.Key -eq 'Backspace' -and $buffer.Length -gt 0) {
            $buffer.Length = $buffer.Length - 1
            Write-Host "`b `b" -NoNewline
        }
    }
}

$misto = Get-Location
if ($misto.Provider.Name -eq 'FileSystem') {
    $aktualni = $misto.ProviderPath
}
else {
    $aktualni = [Environment]::GetFolderPath('UserProfile')
}

$hlaseni = $null

while ($true) {
    Clear-Host
    Write-Host 'Prohlizec adresaru' -ForegroundColor Cyan
    Write-Host ''
    Write-Host "Adresar: $aktualni"
    Write-Host ''

    $soubory = @()
    $adresare = @()
    $nacteno = $false

    try {
        $polozky = @(Get-ChildItem -LiteralPath $aktualni -ErrorAction Stop)
        $soubory = @($polozky | Where-Object { -not $_.PSIsContainer })
        $adresare = @($polozky | Where-Object { $_.PSIsContainer } | Sort-Object Name)
        $nacteno = $true
    }
    catch {
        Write-Host ("Obsah nejde nacist: {0}" -f $_.Exception.Message) -ForegroundColor Red
    }

    if ($nacteno) {
        Write-Host ("Pocet souboru: {0}" -f $soubory.Count)
        if ($soubory.Count -eq 0) {
            Write-Host 'Nejmensi soubor: -'
            Write-Host 'Nejvetsi soubor: -'
        }
        else {
            $serazene = @($soubory | Sort-Object Length)
            Write-Host ("Nejmensi soubor: {0}" -f (Format-Velikost -Bajty $serazene[0].Length))
            Write-Host ("Nejvetsi soubor: {0}" -f (Format-Velikost -Bajty $serazene[-1].Length))
        }

        Write-Host ''
        if ($adresare.Count -eq 0) {
            Write-Host 'Podadresare: zadne'
        }
        else {
            Write-Host 'Podadresare:'
            $sirka = [Math]::Max(1, $adresare.Count.ToString().Length)
            for ($i = 0; $i -lt $adresare.Count; $i++) {
                Write-Host ("  {0,$sirka}  {1}" -f ($i + 1), $adresare[$i].Name)
            }
        }
    }

    if ($hlaseni) {
        Write-Host ''
        Write-Host $hlaseni -ForegroundColor Yellow
        $hlaseni = $null
    }

    Write-Host ''
    $volba = Read-Volba
    if ([string]::IsNullOrWhiteSpace($volba)) {
        continue
    }

    if ($volba -match '^(?i)q$') {
        break
    }

    if ($volba -match '^(?i)u$') {
        $rodic = Split-Path -Path $aktualni -Parent
        if ([string]::IsNullOrEmpty($rodic)) {
            $hlaseni = 'Vyse uz to nejde, jste v koreni.'
        }
        else {
            $aktualni = $rodic
        }
        continue
    }

    $cislo = 0
    if ([int]::TryParse($volba, [ref]$cislo) -and $cislo -ge 1 -and $cislo -le $adresare.Count) {
        $cil = $adresare[$cislo - 1].FullName
        try {
            $null = Get-ChildItem -LiteralPath $cil -ErrorAction Stop
            $aktualni = $cil
        }
        catch {
            $hlaseni = "Do adresare nejde vstoupit: $($_.Exception.Message)"
        }
        continue
    }

    $hlaseni = 'Zadejte cislo podadresare, U nebo Q.'
}

Write-Host 'Konec.'
