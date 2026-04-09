#!/usr/bin/env bash
# Auto Editor Installer
# Usage: bash install.sh [--uninstall]

set -euo pipefail

SKILL_DIR="$HOME/.claude/skills"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

uninstall() {
    echo "========================================="
    echo "  Auto Editor - Uninstaller"
    echo "========================================="
    echo ""
    if [ -d "$SKILL_DIR/auto-editor" ]; then
        rm -rf "$SKILL_DIR/auto-editor"
        echo "  [OK] Removed: auto-editor"
    else
        echo "  [--] Not installed"
    fi
    echo ""
    exit 0
}

main() {
    if [ "${1:-}" = "--uninstall" ]; then
        uninstall
    fi

    echo "========================================="
    echo "  Auto Editor - Installer"
    echo "  Video editing pipeline for Claude Code"
    echo "========================================="
    echo ""

    # Check requirements
    echo "  Checking requirements..."

    if command -v ffmpeg &>/dev/null; then
        echo "  [OK] FFmpeg found"
    else
        echo "  [!!] FFmpeg not found - install it first"
        echo "       https://ffmpeg.org/download.html"
    fi

    if command -v python3 &>/dev/null || command -v python &>/dev/null; then
        echo "  [OK] Python found"
        # Check whisper
        PYTHON_CMD=$(command -v python3 || command -v python)
        if $PYTHON_CMD -c "import whisper" 2>/dev/null; then
            echo "  [OK] openai-whisper installed"
        else
            echo "  [!!] openai-whisper not found"
            echo "       Run: pip install openai-whisper"
        fi
    else
        echo "  [!!] Python not found"
    fi

    echo ""

    # Install skill
    mkdir -p "$SKILL_DIR"

    if [ -d "$SKILL_DIR/auto-editor" ]; then
        rm -rf "$SKILL_DIR/auto-editor"
    fi

    cp -r "$SCRIPT_DIR/skills/auto-editor" "$SKILL_DIR/auto-editor"
    echo "  [OK] Installed: auto-editor"

    # Download Montserrat Bold font
    FONT_DIR="$SKILL_DIR/auto-editor/fonts"
    mkdir -p "$FONT_DIR"

    if [ ! -f "$FONT_DIR/Montserrat-Bold.ttf" ]; then
        echo "  [..] Downloading Montserrat Bold font..."
        curl -sL -o "$FONT_DIR/Montserrat-Bold.ttf" \
            "https://github.com/JulietaUla/Montserrat/raw/master/fonts/ttf/Montserrat-Bold.ttf" 2>/dev/null
        if [ -f "$FONT_DIR/Montserrat-Bold.ttf" ]; then
            echo "  [OK] Montserrat Bold downloaded"
        else
            echo "  [!!] Failed to download font (captions will use fallback)"
        fi
    else
        echo "  [OK] Montserrat Bold already present"
    fi

    echo ""
    echo "========================================="
    echo "  Installation Complete!"
    echo "========================================="
    echo ""
    echo "  Usage:"
    echo "    /auto-editor <video-path>"
    echo "    /auto-editor <video-path> --lang es"
    echo ""
    echo "  Pipeline:"
    echo "    1. Decupagem (silences, fillers, stutters, repeats)"
    echo "    2. J-cut 0.5s (cinematic audio transitions)"
    echo "    3. Zoom 125% alternating per cut"
    echo "    4. Auto captions (Montserrat Bold, yellow)"
    echo ""
    echo "  Uninstall:"
    echo "    bash install.sh --uninstall"
    echo ""
}

main "$@"
