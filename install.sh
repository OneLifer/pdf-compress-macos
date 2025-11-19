#!/bin/bash

# PDF Compression Service - Installation Script for macOS
# Run this script to install and configure the service

echo "=== PDF Compression Service Installer ==="
echo ""

# Check for Homebrew
if ! command -v brew &> /dev/null; then
    echo "❌ Homebrew not found. Installing..."
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

    # Try to load Homebrew into current session
    if [ -f "/opt/homebrew/bin/brew" ]; then
        # Apple Silicon
        eval "$(/opt/homebrew/bin/brew shellenv)"
    elif [ -f "/usr/local/bin/brew" ]; then
        # Intel Mac
        eval "$(/usr/local/bin/brew shellenv)"
    fi

    # Check if brew is now available
    if ! command -v brew &> /dev/null; then
        echo ""
        echo "⚠️  Homebrew was installed but needs a shell restart to work."
        echo "Please close this terminal window and run the installation command again:"
        echo ""
        echo "  bash <(curl -fsSL https://raw.githubusercontent.com/OneLifer/pdf-compress-macos/main/install.sh)"
        echo ""
        exit 1
    fi

    echo "✅ Homebrew installed and loaded"
else
    echo "✅ Homebrew found"
fi

# Install Ghostscript
if ! command -v gs &> /dev/null; then
    echo "📦 Installing Ghostscript..."
    brew install ghostscript
else
    echo "✅ Ghostscript found"
fi

# Install fswatch for file monitoring
if ! command -v fswatch &> /dev/null; then
    echo "📦 Installing fswatch..."
    brew install fswatch
else
    echo "✅ fswatch found"
fi

# Create directories
echo ""
echo "📁 Creating directories..."
mkdir -p "$HOME/Desktop/PDF-Input"
mkdir -p "$HOME/Desktop/PDF-Output"
echo "   Input folder:  $HOME/Desktop/PDF-Input"
echo "   Output folder: $HOME/Desktop/PDF-Output"

# Copy main script
echo ""
echo "📄 Installing compression script..."
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cp "$SCRIPT_DIR/compress-pdf.sh" /usr/local/bin/compress-pdf.sh
chmod +x /usr/local/bin/compress-pdf.sh
echo "   Installed to: /usr/local/bin/compress-pdf.sh"

# Install LaunchAgent
echo ""
echo "⚙️  Installing LaunchAgent..."
cp "$SCRIPT_DIR/com.user.pdfcompressor.plist" ~/Library/LaunchAgents/
echo "   Installed to: ~/Library/LaunchAgents/com.user.pdfcompressor.plist"

# Load the service
echo ""
echo "🚀 Starting service..."
launchctl unload ~/Library/LaunchAgents/com.user.pdfcompressor.plist 2>/dev/null
launchctl load ~/Library/LaunchAgents/com.user.pdfcompressor.plist

echo ""
echo "=== Installation Complete ==="
echo ""
echo "Usage:"
echo "  1. Drop PDF files into: ~/Desktop/PDF-Input"
echo "  2. Compressed files appear in: ~/Desktop/PDF-Output"
echo "  3. Original files are automatically deleted"
echo ""
echo "Log file: ~/Desktop/PDF-Output/compression.log"
echo ""
echo "To uninstall:"
echo "  launchctl unload ~/Library/LaunchAgents/com.user.pdfcompressor.plist"
echo "  rm ~/Library/LaunchAgents/com.user.pdfcompressor.plist"
echo "  rm /usr/local/bin/compress-pdf.sh"
echo ""
