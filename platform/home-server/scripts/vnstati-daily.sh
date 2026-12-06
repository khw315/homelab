#!/bin/bash

# --- CONFIGURATION ---
INTERFACE="enp0s31f6"
NTFY_URL="http://localhost:8015/gaeul"
NTFY_USER="fallinginfall"
NTFY_TOKEN=changeme
PHOTO_PATH="server_daily.png"
CAPTION="Server Daily Bandwidth (Last 24 Hours)"

# IMPROVED DAILY OUTPUT:
# -hg          : Outputs an hourly graph layout (perfect for seeing daily spikes)
# -L           : Large fonts for easy viewing on mobile phones
# --style 3    : Displays average throughput rates
# --scale 150  : Upscales resolution for crisp viewing
vnstati -hg -L --style 3 --scale 150 -i "$INTERFACE" --headertext "$CAPTION" -o "$PHOTO_PATH"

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
