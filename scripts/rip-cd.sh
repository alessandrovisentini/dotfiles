#!/usr/bin/env bash
# Rip an audio CD

set -euo pipefail

DEVICE="${CD_DEVICE:-/dev/sr0}"
OUTPUT_DIR="${1:-$HOME/Music}"

if ! command -v whipper &>/dev/null; then
    echo "whipper not found." >&2
    exit 1
fi

if [[ ! -e "$DEVICE" ]]; then
    echo "No disc detected at $DEVICE. Insert a CD" >&2
    exit 1
fi

TMP_DIR=$(mktemp -d)

# --keep-going: a track that never reads the same twice is skipped instead of
# aborting the whole disc. whipper can't resume, so aborting loses everything.
status=0
whipper cd -d "$DEVICE" rip \
    -O "$TMP_DIR" \
    --keep-going \
    --track-template "%A - %d/%t. %a - %n" \
    --disc-template "%A - %d/%A - %d" || status=$?

# 5 = finished, but with skipped tracks
if ((status != 0 && status != 5)); then
    echo "Rip failed. Files are left in $TMP_DIR" >&2
    exit 1
fi

ALBUM_DIR=$(find "$TMP_DIR" -mindepth 1 -maxdepth 1 -type d)

if ((status == 5)); then
    echo "Rip incomplete, these tracks could not be read reliably:" >&2
    # The cue sheet lists every track, including the skipped ones
    sed -n 's/^FILE "\(.*\)\.flac" WAVE$/\1/p' "$ALBUM_DIR"/*.cue |
        while IFS= read -r track; do
            [[ -e "$ALBUM_DIR/$track.flac" ]] || echo "  $track" >&2
        done
    echo "The other tracks are left in $ALBUM_DIR" >&2
    exit 1
fi

find "$ALBUM_DIR" -type f ! -name '*.flac' -delete

DEST="$OUTPUT_DIR/$(basename "$ALBUM_DIR")"
if [[ -e "$DEST" ]]; then
    echo "Destination already exists: $DEST" >&2
    echo "Ripped files are in $TMP_DIR" >&2
    exit 1
fi

mkdir -p "$OUTPUT_DIR"
mv "$ALBUM_DIR" "$DEST"
rmdir "$TMP_DIR"

echo "Ripped to: $DEST"
