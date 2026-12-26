#!/bin/sh
# iPhone'da etiket okuma ve çeviri için gereken ML Kit dosyalarını uygulamaya koyar.
# Swift paketleri bu dosyaları kendileri ekleyemediği için Xcode her derlemede bunu
# çalıştırır (Runner > Build Phases > ML Kit modelleri). İlk derlemede indirir,
# sonra ios/mlkit_bundles içindeki kopyayı kullanır. Android'de gerekmez.
set -e

SURUM="9.0.3"
ADRES="https://github.com/d-date/google-mlkit-swiftpm/releases/download/$SURUM"
KLASOR="$SRCROOT/mlkit_bundles"
HEDEF="$TARGET_BUILD_DIR/$UNLOCALIZED_RESOURCES_FOLDER_PATH"

# $1: dosya adı, $2: beklenen SHA-256 özeti (değişmiş dosya kabul edilmez)
ekle() {
  if [ ! -d "$KLASOR/$1" ]; then
    mkdir -p "$KLASOR"
    curl -fsSL --retry 3 -o "$KLASOR/$1.zip" "$ADRES/$1.zip"
    echo "$2  $KLASOR/$1.zip" | shasum -a 256 -c -
    unzip -q -o "$KLASOR/$1.zip" -d "$KLASOR"
    rm "$KLASOR/$1.zip"
  fi
  mkdir -p "$HEDEF"
  rsync -a --delete "$KLASOR/$1" "$HEDEF/"
}

ekle LatinOCRResources.bundle c790283599f67708c06fd93de61d96823ce2ad984ad00bfda5922afda0861758
ekle MLKitTranslate_resource.bundle c64df63204a0cfa31c85efa8329ec1241b06849cfe47b03039e4868fecd25e47
