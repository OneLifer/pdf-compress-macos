#!/bin/bash

# PDF Compression Script for macOS
# Monitors input folder, compresses PDFs, outputs to separate folder, deletes originals

# Configuration
INPUT_DIR="$HOME/Desktop/PDF-Input"
OUTPUT_DIR="$HOME/Desktop/PDF-Output"
LOG_FILE="$HOME/Desktop/PDF-Output/compression.log"

# Compression quality settings for Ghostscript
# Options: screen (72dpi), ebook (150dpi), printer (300dpi), prepress (300dpi, color preserving)
QUALITY="ebook"

# Create directories if they don't exist
mkdir -p "$INPUT_DIR"
mkdir -p "$OUTPUT_DIR"

# Logging function
log_message() {
    echo "$(date '+%Y-%m-%d %H:%M:%S') - $1" >> "$LOG_FILE"
}

# Compression function
compress_pdf() {
    local input_file="$1"
    local filename=$(basename "$input_file")
    local output_file="$OUTPUT_DIR/${filename%.*}_compressed.pdf"
    
    # Get original file size
    local original_size=$(stat -f%z "$input_file" 2>/dev/null || stat -c%s "$input_file" 2>/dev/null)
    local original_size_mb=$(echo "scale=2; $original_size / 1048576" | bc)
    
    log_message "Processing: $filename (${original_size_mb}MB)"
    
    # Compress using Ghostscript
    gs -sDEVICE=pdfwrite \
       -dCompatibilityLevel=1.4 \
       -dPDFSETTINGS=/$QUALITY \
       -dNOPAUSE \
       -dQUIET \
       -dBATCH \
       -dColorImageDownsampleType=/Bicubic \
       -dColorImageResolution=150 \
       -dGrayImageDownsampleType=/Bicubic \
       -dGrayImageResolution=150 \
       -dMonoImageDownsampleType=/Bicubic \
       -dMonoImageResolution=150 \
       -sOutputFile="$output_file" \
       "$input_file" 2>> "$LOG_FILE"
    
    if [ $? -eq 0 ]; then
        # Get compressed file size
        local compressed_size=$(stat -f%z "$output_file" 2>/dev/null || stat -c%s "$output_file" 2>/dev/null)
        local compressed_size_mb=$(echo "scale=2; $compressed_size / 1048576" | bc)
        local reduction=$(echo "scale=0; (1 - $compressed_size / $original_size) * 100" | bc)
        
        log_message "Success: $filename -> ${compressed_size_mb}MB (${reduction}% reduction)"
        
        # Delete original file
        rm "$input_file"
        log_message "Deleted original: $filename"
        
        # Send macOS notification
        osascript -e "display notification \"${filename} compressed: ${original_size_mb}MB → ${compressed_size_mb}MB (${reduction}% saved)\" with title \"PDF Compressed\""
    else
        log_message "Error: Failed to compress $filename"
        osascript -e "display notification \"Failed to compress ${filename}\" with title \"PDF Compression Error\""
    fi
}

# Main monitoring loop
log_message "=== PDF Compression Service Started ==="
log_message "Monitoring: $INPUT_DIR"
log_message "Output to: $OUTPUT_DIR"

# Process any existing files first
for pdf in "$INPUT_DIR"/*.pdf "$INPUT_DIR"/*.PDF; do
    [ -f "$pdf" ] && compress_pdf "$pdf"
done

# Use fswatch to monitor for new files
if command -v fswatch &> /dev/null; then
    fswatch -0 --event Created --event MovedTo "$INPUT_DIR" | while read -d "" event; do
        if [[ "$event" == *.pdf ]] || [[ "$event" == *.PDF ]]; then
            # Wait a moment for file to finish writing
            sleep 1
            [ -f "$event" ] && compress_pdf "$event"
        fi
    done
else
    # Fallback: polling method if fswatch not available
    log_message "Warning: fswatch not found, using polling method"
    while true; do
        for pdf in "$INPUT_DIR"/*.pdf "$INPUT_DIR"/*.PDF; do
            [ -f "$pdf" ] && compress_pdf "$pdf"
        done
        sleep 5
    done
fi
