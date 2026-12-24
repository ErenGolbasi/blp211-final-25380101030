# Ses üretim araçlarını kurar ve modelleri indirir (~3,8 GB, kablolu ağda çalıştır).
# Yarıda kesilirse yeniden çalıştır: inen dosyalar baştan indirilmez.
# Çalıştırma: & .\tool\voices\setup.ps1
# Telefon ağından indirmek için: & .\tool\voices\setup.ps1 -AllowWifi
param([switch]$AllowWifi)
$ErrorActionPreference = 'Stop'
$home_ = 'C:\Users\Excalibur\AI\okibi-ses'
$py = "$home_\.venv\Scripts\python.exe"

# Kablosuz telefon ağında mobil kota harcanmasın.
if (-not $AllowWifi -and -not (Get-NetAdapter -Physical | Where-Object { $_.Status -eq 'Up' -and $_.PhysicalMediaType -eq '802.3' })) {
    Write-Host 'Kablolu ag bagli degil, indirme baslatilmadi.' -ForegroundColor Yellow
    exit 1
}
if (-not (Test-Path "$home_\.venv\Lib\site-packages\torch")) {
    Write-Host 'PyTorch bulunamadi.' -ForegroundColor Red
    exit 1
}

$env:UV_HTTP_TIMEOUT = '120'
# Chatterbox arayuz ve Cince/Japonca parcalari olmadan kurulur; gerekmiyorlar.
# PyPI'daki surum v3 modelini tanimaz; kod GitHub'dan alinir.
uv pip install --python $py --no-deps kokoro 'chatterbox-tts @ git+https://github.com/resemble-ai/chatterbox.git@master'
if ($LASTEXITCODE) { exit 1 }
uv pip install --python $py 'transformers==5.2.0' 'diffusers==0.29.0' 'librosa==0.11.0' `
    'safetensors' 'conformer==0.3.2' s3tokenizer omegaconf pyloudnorm soundfile loguru `
    'misaki[en]>=0.9.4' huggingface_hub setuptools pip sympy networkx jinja2 `
    'resemble-perth @ git+https://github.com/resemble-ai/Perth.git@master'
if ($LASTEXITCODE) { exit 1 }

$env:HF_HUB_DISABLE_TELEMETRY = '1'
for ($try = 1; $try -le 20; $try++) {
    & $py "$PSScriptRoot\download.py" "$home_\models"
    if ($LASTEXITCODE -eq 0) { Write-Host 'KURULUM TAMAM' -ForegroundColor Green; exit 0 }
    Write-Host "Baglanti koptu, kaldigi yerden yeniden deneniyor ($try)"
    Start-Sleep -Seconds 5
}
exit 1
