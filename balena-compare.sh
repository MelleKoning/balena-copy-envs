#!/bin/bash

# Check 2 parameters
if [ $# -ne 2 ]; then
    echo "Usage: $0 <device_uuid_1> <device_uuid_2>"
    exit 1
fi

# Check dependencies
for cmd in balena jq diff; do
    if ! command -v $cmd &> /dev/null; then
        echo "Error: $cmd is not installed."
        exit 1
    fi
done

echo "Fetching and flattening variables for Device $1 and Device $2..."

# Function to fetch and flatten env vars into a single line per variable
get_flattened_envs() {
    # Output format: [serviceName] NAME=VALUE
    # We use -r for raw output to avoid extra quotes
    balena env list --device "$1" --json | jq -r '
        map({
            name, 
            value, 
            service: (.serviceName // "all services")
        }) 
        | sort_by(.service, .name) 
        | .[] 
        | "[\(.service)] \(.name)=\(.value)"'
}

# Temporary files
FILE1="dev1_flat.txt"
FILE2="dev2_flat.txt"

get_flattened_envs "$1" > "$FILE1"
get_flattened_envs "$2" > "$FILE2"

# Perform the comparison
if diff "$FILE1" "$FILE2" > /dev/null; then
    echo "✅ MATCH: Device $1 and Device $2 have identical environment variables."
    rm "$FILE1" "$FILE2"
    exit 0
else
    echo "❌ MISMATCH: Differences found between devices."
    echo "--------------------------------------------------------------------------------"
    printf "%-40s | %-40s\n" "Device $1" "Device $2"
    echo "--------------------------------------------------------------------------------"
    
    # Side-by-side comparison of the flattened lines
    diff -y --suppress-common-lines -W 120 "$FILE1" "$FILE2"
    
    rm "$FILE1" "$FILE2"
    exit 1
fi