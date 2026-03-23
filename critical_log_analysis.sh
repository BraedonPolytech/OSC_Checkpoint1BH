#!/bin/bash
# Made with Copilot assitance according to the checkpoint 1 task 3 requirements
# =====================================================================
# Script: critical_log_analysis.sh
# Purpose: Analyse a log file
# Author: Braedon Hume
# Date: 23/03/2026
# =====================================================================

# Creates file for output
touch ./top10_critical.txt

# Check if the input is empty
if [[ -z "$1" ]]; then
    echo "ERROR: Provide a file"
    exit 1
fi

# Store input
log_file="$1"

# Checks if the file exists
if [[ ! -f "$log_file" ]]; then
    echo "ERROR: File '$log_file' not found"
    exit 1
fi

echo "Processing log file: $log_file"

# Extracts lines that contain one of the keywords
filtered_lines=$(grep -iE 'ERROR|CRITICAL|FATAL' "$log_file")

# Tokenizes lines by changing spaces to new lines and removing punctuations then removes empty lines
tokens=$(echo "$filtered_lines" \
	| tr '[[:space:]]' '\n' \
	| sed 's/[^a-zA-Z0-9]//g' \
	| grep -v '^$')

# Sort alphabetically first, Then count consecutive duplicates, Then sort by count descending
echo "$tokens" | sort | uniq -c | sort -rn | head -10 \
  > top10_critical.txt

cat top10_critical.txt

echo "Results saved to top10_critical.txt"
