#!/usr/bin/env zsh

# Script to set EXIF data for sequential images
# Works on both macOS and Linux with zsh

# Configuration
TIMEZONE="Europe/Rome"
CAMERA_MAKE="Ricoh"
CAMERA_MODEL="FF-3 AF"
FILE_PREFIX="000001030"
FILE_EXTENSION="jpg"
START_NUM=1
END_NUM=38

# Detect OS for date command syntax
if [[ "$OSTYPE" == "darwin"* ]]; then
    # macOS
    DATE_CMD="date -v+\${seconds}S"
else
    # Linux
    DATE_CMD="date -d @\$((current_time + seconds))"
fi

# Get current timestamp for Linux
if [[ "$OSTYPE" != "darwin"* ]]; then
    current_time=$(date +%s)
fi

# Loop through images in reverse order
for i in {38..1}; do
    filename=$(printf "${FILE_PREFIX}%03d.${FILE_EXTENSION}" $((39-i)))
    seconds=$i
    
    if [[ "$OSTYPE" == "darwin"* ]]; then
        # macOS
        timestamp=$(TZ="${TIMEZONE}" eval "$DATE_CMD" '+%Y:%m:%d %H:%M:%S')
    else
        # Linux
        timestamp=$(TZ="${TIMEZONE}" eval "$DATE_CMD" '+%Y:%m:%d %H:%M:%S')
    fi
    
    echo "Processing $filename with timestamp: $timestamp"
    
    exiftool \
        -DateTimeOriginal="$timestamp" \
        -CreateDate="$timestamp" \
        -ModifyDate="$timestamp" \
        -OffsetTime="+01:00" \
        -OffsetTimeOriginal="+01:00" \
        -OffsetTimeDigitized="+01:00" \
        -Make="$CAMERA_MAKE" \
        -Model="$CAMERA_MODEL" \
        -overwrite_original \
        "$filename"
done

echo "Done! Processed $END_NUM images."