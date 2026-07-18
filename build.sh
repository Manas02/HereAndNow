#!/bin/bash

# Auto-detect the current SDK path
SDK_ROOT=$(cat "$HOME/Library/Application Support/Garmin/ConnectIQ/current-sdk.cfg")
MONKEYC="$SDK_ROOT/bin/monkeyc"

DEVICE_DIR="$HOME/Library/Application Support/Garmin/ConnectIQ/Devices"
JUNGLE="monkey.jungle"
DEV_KEY="developer_key"
APP_NAME="HereAndNow"
MANIFEST="manifest.xml"

mkdir -p bin

DEVICES=()
for d in "$DEVICE_DIR"/*/; do
    if [ -d "$d" ]; then
        DEVICES+=("$(basename "$d")")
    fi
done

PRODUCTS_XML="        <iq:products>"
for DEVICE in "${DEVICES[@]}"; do
    PRODUCTS_XML+="\n            <iq:product id=\"$DEVICE\"/>"
done
PRODUCTS_XML+="\n        </iq:products>"

awk -v new_xml="$PRODUCTS_XML" '
/<iq:products>/ { print new_xml; in_block=1; next }
/<\/iq:products>/ { in_block=0; next }
!in_block { print }
' "$MANIFEST" > temp_manifest.xml && mv temp_manifest.xml "$MANIFEST"

# Use the dynamically found monkeyc path
"$MONKEYC" -f "$JUNGLE" -o "bin/${APP_NAME}.iq" -y "$DEV_KEY" -e -r -w

for DEVICE in "${DEVICES[@]}"; do
    "$MONKEYC" -d "$DEVICE" -f "$JUNGLE" -o "bin/${APP_NAME}-${DEVICE}.prg" -y "$DEV_KEY" -w
done