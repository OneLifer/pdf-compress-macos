# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

This is a macOS automation service that monitors a "hot folder" for PDF files and automatically compresses them using Ghostscript. It's a zero-touch workflow where users drop PDFs into an input folder and retrieve compressed versions from an output folder.

**Key workflow:**
1. User drops PDF into `~/Desktop/PDF-Input`
2. Service detects file (via `fswatch` or polling fallback)
3. Ghostscript compresses the PDF (typically 50-80% size reduction)
4. Compressed file appears in `~/Desktop/PDF-Output` with `_compressed` suffix
5. Original file is automatically deleted
6. macOS notification shows compression results

## Architecture

### Three-Component System

1. **compress-pdf.sh** - Core compression script that:
   - Monitors the input directory for new PDFs
   - Uses Ghostscript with configurable quality presets (`screen`, `ebook`, `printer`, `prepress`)
   - Logs all operations to `~/Desktop/PDF-Output/compression.log`
   - Sends macOS notifications on success/failure
   - Automatically deletes originals after successful compression
   - Falls back to polling if `fswatch` is unavailable

2. **com.user.pdfcompressor.plist** - LaunchAgent configuration that:
   - Runs the service at login (`RunAtLoad`)
   - Keeps the service alive (`KeepAlive`)
   - Redirects stdout/stderr to `/tmp/pdfcompressor.out` and `/tmp/pdfcompressor.err`

3. **install.sh** - Automated installer that:
   - Checks for/installs Homebrew if needed
   - Installs dependencies (Ghostscript, fswatch)
   - Copies script to `/usr/local/bin/`
   - Installs LaunchAgent plist
   - Loads the service

### File Monitoring Strategy

The script uses a dual-mode monitoring approach:
- **Primary:** `fswatch` with event filtering for Created/MovedTo events
- **Fallback:** Polling every 5 seconds if `fswatch` is unavailable

## Common Commands

### Installation

**One-line install (recommended):**
```bash
bash <(curl -fsSL https://raw.githubusercontent.com/OneLifer/pdf-compress-macos/main/install.sh)
```

**Clone and install:**
```bash
git clone https://github.com/OneLifer/pdf-compress-macos.git
cd pdf-compress-macos
chmod +x install.sh
./install.sh
```

**Manual installation (if automated install fails):**
```bash
brew install ghostscript fswatch
curl -fsSL https://raw.githubusercontent.com/OneLifer/pdf-compress-macos/main/compress-pdf.sh -o /usr/local/bin/compress-pdf.sh
chmod +x /usr/local/bin/compress-pdf.sh
curl -fsSL https://raw.githubusercontent.com/OneLifer/pdf-compress-macos/main/com.user.pdfcompressor.plist -o ~/Library/LaunchAgents/com.user.pdfcompressor.plist
launchctl load ~/Library/LaunchAgents/com.user.pdfcompressor.plist
```

### Service Management
```bash
# Stop service
launchctl unload ~/Library/LaunchAgents/com.user.pdfcompressor.plist

# Start service
launchctl load ~/Library/LaunchAgents/com.user.pdfcompressor.plist

# Check status
launchctl list | grep pdfcompressor

# View logs
cat ~/Desktop/PDF-Output/compression.log
cat /tmp/pdfcompressor.err
```

### Testing
```bash
# Test compression manually (without service)
/usr/local/bin/compress-pdf.sh

# Or test a single file with Ghostscript directly
gs -sDEVICE=pdfwrite -dPDFSETTINGS=/ebook -dBATCH -dNOPAUSE -sOutputFile=output.pdf input.pdf
```

### Uninstallation
```bash
launchctl unload ~/Library/LaunchAgents/com.user.pdfcompressor.plist
rm ~/Library/LaunchAgents/com.user.pdfcompressor.plist
rm /usr/local/bin/compress-pdf.sh
rm -rf ~/Desktop/PDF-Input ~/Desktop/PDF-Output  # Optional
```

## Configuration

### Compression Quality

Quality is controlled by the `QUALITY` variable in `compress-pdf.sh`:
- `screen` - 72 DPI, minimal size
- `ebook` - 150 DPI (default), balanced for email
- `printer` - 300 DPI, for printing
- `prepress` - 300 DPI, color preserving

### Folder Locations

To change input/output directories, edit variables in `compress-pdf.sh`:
```bash
INPUT_DIR="$HOME/Desktop/PDF-Input"
OUTPUT_DIR="$HOME/Desktop/PDF-Output"
LOG_FILE="$HOME/Desktop/PDF-Output/compression.log"
```

After changing, restart the service with `launchctl unload` then `launchctl load`.

## Ghostscript Compression Details

The compression uses these key Ghostscript parameters:
- `-dPDFSETTINGS=/$QUALITY` - Applies quality preset
- `-dCompatibilityLevel=1.4` - PDF version compatibility
- Downsampling at 150 DPI for color, grayscale, and mono images (regardless of quality preset)
- Bicubic downsampling method for better quality

## Dependencies

- **macOS 10.14+** - Required for LaunchAgent and `osascript`
- **Homebrew** - Package manager for dependencies
- **Ghostscript** - PDF compression engine (`gs` command)
- **fswatch** - File system monitoring (optional, falls back to polling)
- **bc** - Calculator for size reduction percentage

## Troubleshooting

- Service status: `launchctl list | grep pdfcompressor`
- Error logs: `/tmp/pdfcompressor.err`
- Compression log: `~/Desktop/PDF-Output/compression.log`
- Files must have `.pdf` or `.PDF` extension to be processed
