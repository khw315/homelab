#!/bin/bash

# ==============================================================================
# qBittorrent - Torrent Added Hook Script
# ==============================================================================
# Configure this to point to your running qbt-api instance.
# Docker default: http://localhost:8001
# Local default:  http://localhost:8000
API_URL="http://localhost:8001/api/torrent/added"

# qBittorrent Parameters (Passed as positional arguments):
#   %N -> Torrent Name ($1)
#   %I -> Info Hash     ($2)
#   %L -> Category      ($3)
# ==============================================================================

NAME="$1"
HASH="$2"
CATEGORY="$3"

# Validate minimum required fields
if [ -z "$NAME" ] || [ -z "$HASH" ]; then
    echo "Error: Missing required arguments."
    echo "Usage: $0 \"<torrent_name>\" \"<info_hash>\" \"[category]\""
    exit 1
fi

echo "Sending 'Torrent Added' notification to $API_URL..."
echo "  Name:     $NAME"
echo "  Hash:     $HASH"
echo "  Category: $CATEGORY"

# Send form-urlencoded POST request
response=$(curl -s -w "\nHTTP_STATUS:%{http_code}" -X POST "$API_URL" \
  --data-urlencode "name=$NAME" \
  --data-urlencode "hash=$HASH" \
  --data-urlencode "category=$CATEGORY")

# Check status code
http_status=$(echo "$response" | tr -d '\r' | tail -n 1 | cut -d':' -f2)
response_body=$(echo "$response" | head -n -1)

if [ "$http_status" -eq 200 ] || [ "$http_status" -eq 201 ]; then
    echo "Success: Notification sent successfully. Response: $response_body"
    exit 0
else
    echo "Error: Failed to send notification. HTTP Status: $http_status. Response: $response_body"
    exit 1
fi
