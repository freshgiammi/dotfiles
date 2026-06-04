#!/usr/bin/env zsh

# Script to set EXIF data for sequential images
# Works on both macOS and Linux with zsh
# Usage: ./set_exif.zsh [/path/to/folder]  (defaults to current directory)

# Configuration
TIMEZONE="Europe/Rome"
CAMERA_MAKE="Ricoh"
CAMERA_MODEL="FF-3 AF"

# Use first argument if provided, otherwise use PWD
# Use quoting carefully to handle spaces and colons
if [[ $# -gt 0 ]]; then
    TARGET_DIR="$*"
else
    TARGET_DIR="$PWD"
fi

echo "Target directory: ${TARGET_DIR}"

# Use find to collect images — avoids all zsh glob issues with special chars
images=()
while IFS= read -r f; do
    images+=("$f")
done < <(find "$TARGET_DIR" -maxdepth 1 \( -iname "*.jpg" -o -iname "*.jpeg" \) | sort)

if [[ ${#images[@]} -eq 0 ]]; then
    echo "No JPG images found in ${TARGET_DIR}"
    exit 1
fi

TOTAL=${#images[@]}
echo "Found ${TOTAL} images"

# Get current timestamp (epoch) for Linux
if [[ "$OSTYPE" != "darwin"* ]]; then
    current_time=$(date +%s)
fi

# Detect DST offset for the timezone dynamically (+0100 or +0200)
tz_offset=$(TZ="${TIMEZONE}" date '+%z')
# Convert +0200 → +02:00
tz_formatted="${tz_offset:0:3}:${tz_offset:3:2}"
echo "Timezone offset: ${tz_formatted}"
echo ""

# Loop: image[1] gets offset TOTAL seconds (oldest), image[TOTAL] gets 1s (newest)
for i in {1..${TOTAL}}; do
    filename="${images[$i]}"
    basename="${filename:t}"
    seconds=$((TOTAL + 1 - i))

    if [[ "$OSTYPE" == "darwin"* ]]; then
        timestamp=$(TZ="${TIMEZONE}" date -v+${seconds}S '+%Y:%m:%d %H:%M:%S')
    else
        timestamp=$(TZ="${TIMEZONE}" date -d "@$((current_time + seconds))" '+%Y:%m:%d %H:%M:%S')
    fi

    echo "Processing $basename → $timestamp"

    exiftool \
        -DateTimeOriginal="$timestamp" \
        -CreateDate="$timestamp" \
        -ModifyDate="$timestamp" \
        -OffsetTime="${tz_formatted}" \
        -OffsetTimeOriginal="${tz_formatted}" \
        -OffsetTimeDigitized="${tz_formatted}" \
        -Make="${CAMERA_MAKE}" \
        -Model="${CAMERA_MODEL}" \
        -overwrite_original \
        "$filename"
done

echo ""
echo "Done! Processed ${TOTAL} images."
