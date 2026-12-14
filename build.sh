#!/bin/bash
export LANG=C.UTF-8 LC_ALL=C.UTF-8
set -e
cd ~/workspace/android-build
export JAVA_HOME=$PWD/jdk
export PATH=$JAVA_HOME/bin:$PATH
BT=$PWD/sdk/build-tools/34.0.0
AJAR=$PWD/sdk/platforms/android-34/android.jar
rm -rf build && mkdir -p build/compiled build/classes build/dex
# compile resources
$BT/aapt2 compile --dir app/res -o build/compiled/res.zip
$BT/aapt2 link -o build/unsigned.apk -I $AJAR --manifest app/AndroidManifest.xml \
  -A app/assets --min-sdk-version 26 --target-sdk-version 34 build/compiled/res.zip
# compile java
javac -source 17 -target 17 -cp $AJAR -d build/classes app/src/com/chang/wangkao/MainActivity.java
# dex
$BT/d8 --lib $AJAR --min-api 26 --output build/dex build/classes/com/chang/wangkao/*.class
# add dex to apk
cd build/dex && zip -q ../unsigned.apk classes.dex && cd ../..
# align + sign (self-signed release key, generated locally)
$BT/zipalign -f -p 4 build/unsigned.apk build/aligned.apk
if [ ! -f wang-kao.keystore ]; then
  keytool -genkeypair -keystore wang-kao.keystore -alias wangkao -keyalg RSA -keysize 2048 \
    -validity 10000 -storepass wangkao123 -keypass wangkao123 \
    -dname "CN=WangKao, O=Chang, C=TW"
fi
mkdir -p ~/workspace/your_files/wang-kao-apk
$BT/apksigner sign --ks wang-kao.keystore --ks-pass pass:wangkao123 --key-pass pass:wangkao123 \
  --out ~/workspace/your_files/wang-kao-apk/望尻車輛掃描.apk build/aligned.apk
echo BUILD_OK
