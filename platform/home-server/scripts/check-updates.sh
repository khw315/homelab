#!/bin/bash

# ==========================================
# CONFIGURATION
# ==========================================
NTFY_URL="http://localhost:8015/gaeul"
NTFY_TOKEN=changeme
HOSTNAME=$(hostname)

# ==========================================
# EXTRACT UBUNTU UPDATE INFO
# ==========================================
# Ubuntu stores pending update counts here
UPDATE_STAT_FILE="/var/lib/update-notifier/updates-available"

if [ -f "$UPDATE_STAT_FILE" ]; then
    # Read the file and parse regular vs security updates
    UPDATES=$(cat "$UPDATE_STAT_FILE" | grep -E "packages? can be updated|updates? is a security update" | sed 's/^ *//')

    # Extract just the numbers for logic checking
    REGULAR_COUNT=$(echo "$UPDATES" | grep -oE '[0-9]+ packages? can be updated' | grep -oE '[0-9]+' || echo 0)
    SECURITY_COUNT=$(echo "$UPDATES" | grep -oE '[0-9]+ updates? is a security update' | grep -oE '[0-9]+' || echo 0)
    TOTAL_UPDATES=$((REGULAR_COUNT + SECURITY_COUNT))
else
    echo "Ubuntu update statistics file not found. Make sure update-notifier-common is installed."
    exit 1
fi

# ==========================================
# NOTIFICATION LOGIC
# ==========================================
if [ "$TOTAL_UPDATES" -gt 0 ]; then
    echo "Found pending updates. Sending ntfy notification..."

    # Format a clean message body for ntfy
    MESSAGE=$(cat <<EOF
Server: $HOSTNAME
$UPDATES
EOF
)

    # Set priority to 'high' if there are security updates, otherwise 'default'
    PRIORITY="default"
    TAGS="sparrow,package"
    if [ "$SECURITY_COUNT" -gt 0 ]; then
        PRIORITY="high"
        TAGS="sparrow,warning,lock"
    fi

    # Send to your private ntfy instance
    curl -H "Authorization: Bearer $NTFY_TOKEN" \
         -H "Title: Pending Updates on $HOSTNAME" \
         -H "Priority: $PRIORITY" \
         -H "Tags: $TAGS" \
         -d "$MESSAGE" \
         "$NTFY_URL"
else
    echo "System is up to date."
fi
