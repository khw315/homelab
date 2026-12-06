#!/bin/bash

# --- CONFIGURATION ---
INTERFACE="enp0s31f6" # <-- REPLACE THIS (e.g., enp3s0, eth1, etc.)
NTFY_URL="http://localhost:8015/gaeul"
NTFY_USER="fallinginfall"
NTFY_TOKEN=changeme
PHOTO_PATH="server_monthly.png"
CAPTION="Server Monthly Bandwidth"

# Generate the monthly traffic report image
#vnstati -m 1 -i "$INTERFACE" --headertext "$CAPTION" -o "$PHOTO_PATH"
vnstati -vs -L --style 3 --scale 150 -i "$INTERFACE" --headertext "$CAPTION" -o "$PHOTO_PATH"

# Only attempt to send and clean up if the image was successfully created
if [ -f "$PHOTO_PATH" ]; then
  # Send to local ntfy
  curl -S -X POST "$NTFY_URL" \
      -H "Authorization: Bearer $NTFY_TOKEN" \
      -H "Title: $CAPTION" \
      -T "$PHOTO_PATH"

  # Clean up
  rm "$PHOTO_PATH"
else
  echo "Error: vnstati failed to generate $PHOTO_PATH."
fi

#clear

