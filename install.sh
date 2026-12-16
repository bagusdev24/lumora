
#!/bin/bash

set -e

APP_NAME="lumora"
MODE="${1:-install}"

# Masuk ke root project
cd "$(dirname "$0")"

echo "======================================"
echo "         LUMORA BUILD SCRIPT          "
echo "======================================"

# Validasi mode
if [[ "$MODE" != "build" && "$MODE" != "install" ]]; then
    echo "[ERROR] Mode tidak valid."
    echo "Gunakan: ./install.sh build atau ./install.sh install"
    exit 1
fi

# Cek Flutter
if ! command -v flutter &> /dev/null; then
    echo "[ERROR] Flutter tidak ditemukan di PATH."
    exit 1
fi

# Cek pubspec.yaml
if [ ! -f "pubspec.yaml" ]; then
    echo "[ERROR] pubspec.yaml tidak ditemukan!"
    exit 1
fi

# Ambil version dari pubspec.yaml
VERSION=$(awk '/^version:/ {print $2; exit}' pubspec.yaml)

if [ -z "$VERSION" ]; then
    echo "[ERROR] Version tidak ditemukan di pubspec.yaml!"
    exit 1
fi

# Konfigurasi APK
APK_DIR="build/app/outputs/flutter-apk"
ORIGINAL_APK="$APK_DIR/app-release.apk"
APK_NAME="${APP_NAME}-${VERSION}.apk"
APK_PATH="$APK_DIR/$APK_NAME"

echo ""
echo "App Name : $APP_NAME"
echo "Version  : $VERSION"
echo "APK Name : $APK_NAME"
echo "Mode     : $MODE"
echo ""

# Build APK release
echo "======================================"
echo "[1] Building Lumora APK (release)..."
echo "======================================"

if ! flutter build apk --release; then
    echo "[ERROR] Build APK gagal!"
    exit 1
fi

# Validasi hasil build
if [ ! -f "$ORIGINAL_APK" ]; then
    echo "[ERROR] APK hasil build tidak ditemukan!"
    exit 1
fi

# Rename APK
echo ""
echo "======================================"
echo "[2] Renaming APK..."
echo "======================================"

# Pindahkan APK, bukan menyalin
mv -f "$ORIGINAL_APK" "$APK_PATH"

# Pastikan APK hasil rename tersedia
if [ ! -f "$APK_PATH" ]; then
    echo "[ERROR] Rename APK gagal!"
    exit 1
fi

# Pastikan APK default tidak tersisa
if [ -f "$ORIGINAL_APK" ]; then
    rm -f "$ORIGINAL_APK"
fi

echo "[OK] APK berhasil di-build."
echo "[OK] APK default sudah dibersihkan."
echo "Name : $APK_NAME"
echo "Path : $APK_PATH"
echo "Size : $(du -h "$APK_PATH" | cut -f1)"
echo ""

# Berhenti jika mode build
if [ "$MODE" == "build" ]; then
    echo "[DONE] Build Lumora APK selesai!"
    exit 0
fi

# Cek ADB
if ! command -v adb &> /dev/null; then
    echo "[ERROR] ADB tidak ditemukan di PATH."
    echo "[INFO] APK tersedia: $APK_PATH"
    exit 1
fi

# Cek perangkat Android
DEVICES=$(adb devices | awk '$2 == "device" {print $1}')
DEVICE_COUNT=$(echo "$DEVICES" | grep -c '[^[:space:]]' || true)

if [ "$DEVICE_COUNT" -eq 0 ]; then
    echo "[WARNING] Tidak ada device Android terhubung."
    echo "[OK] APK sudah tersedia: $APK_PATH"
    exit 1
fi

# Pilih perangkat jika lebih dari satu
if [ "$DEVICE_COUNT" -gt 1 ]; then
    echo "Pilih perangkat Android:"

    select DEVICE in $DEVICES; do
        if [ -n "$DEVICE" ]; then
            break
        fi

        echo "Pilihan tidak valid."
    done
else
    DEVICE="$DEVICES"
fi

echo "[OK] Device: $DEVICE"

# Install APK
echo ""
echo "======================================"
echo "[3] Installing Lumora..."
echo "======================================"

if ! adb -s "$DEVICE" install -r "$APK_PATH"; then
    echo "[ERROR] Instalasi APK gagal!"
    exit 1
fi

echo "[OK] Instalasi Lumora berhasil!"

# Deteksi file Gradle
GRADLE_FILE=""

if [ -f "android/app/build.gradle.kts" ]; then
    GRADLE_FILE="android/app/build.gradle.kts"
elif [ -f "android/app/build.gradle" ]; then
    GRADLE_FILE="android/app/build.gradle"
fi

# Ambil applicationId
PACKAGE_NAME=""

if [ -n "$GRADLE_FILE" ]; then
    PACKAGE_NAME=$(awk -F "[\"']" \
        '/^[[:space:]]*applicationId[[:space:]=]/ {print $2; exit}' \
        "$GRADLE_FILE")
fi

# Jalankan aplikasi
if [ -n "$PACKAGE_NAME" ]; then
    echo ""
    echo "======================================"
    echo "[4] Launching Lumora..."
    echo "======================================"

    if adb -s "$DEVICE" shell monkey \
        -p "$PACKAGE_NAME" \
        -c android.intent.category.LAUNCHER 1; then

        echo "[OK] Lumora dijalankan."
    else
        echo "[WARNING] Gagal menjalankan Lumora otomatis."
        echo "Silakan buka aplikasi secara manual."
    fi
else
    echo "[WARNING] applicationId tidak ditemukan."
    echo "Silakan buka Lumora secara manual."
fi

echo ""
echo "======================================"
echo "[DONE] Proses selesai!"
echo "======================================"
echo "App     : $APP_NAME"
echo "Version : $VERSION"
echo "Package : $PACKAGE_NAME"
echo "Device  : $DEVICE"
echo "APK     : $APK_PATH"
echo "Size    : $(du -h "$APK_PATH" | cut -f1)"
