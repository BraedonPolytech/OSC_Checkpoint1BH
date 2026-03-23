#!/bin/bash
# Made with Copilot assitance according to the checkpoint 1 task 2 requirements
# =====================================================================
# Script : onboard_users.sh
# Purpose : To automate user onboarding
# Author : Braedon Hume
# Date : 20/03/2026
# =====================================================================

# Check if script is run with sudo/root privileges
if [[ $EUID -ne 0 ]]; then
    echo "ERROR: This script must be run with sudo or as root."
    exit 1
fi

# Setup for file to log errors and proccesses
sudo touch /var/log/user_onboarding_audit.log
LOG_FILE=/var/log/user_onboarding_audit.log

# Function to append messages to another file
log() {
	local message="$1"
	local timestamp
	timestamp=$(date '+%Y-%m-%d %H:%M:%S')
	echo "[$timestamp]  $message" | tee -a "$LOG_FILE" 
}

# File that the script uses
INPUT_FILE="users.csv"

# Check that the file exists
if [[ ! -f "$INPUT_FILE" ]]; then
  log "ERROR: $INPUT_FILE not found -- ending"
  exit 1
fi
log "$INPUT_FILE found user onboarding -- starting"

# Read the CSV line by line
while IFS=',' read -r username groupname shell; do

  # Check all fields are not empty
  if [[ -z "$username" || -z "$groupname" || -z "$shell" ]]; then
	log "ERROR: Missing field(s) in record -- skipping"
	continue # skip to next loop iteration
  fi

  # Skip blank lines
  if [[ -z "$username" && -z "$groupname" && -z "$shell" ]]; then
    continue
  fi

  # Skip comment lines starting with '#'
  if [[ "$username" =~ ^# ]]; then
    continue
  fi

  # Validate username: only lowercase letters, digits, hyphens, underscores
  if ! [[ "$username" =~ ^[a-z][a-z0-9_-]{0,31}$ ]]; then
        log "ERROR: Invalid username '$username' -- skipping"
        continue # skip to next loop iteration
  fi

  # Validate that the shell exists on this system
  if ! grep -qx "$shell" /etc/shells; then
	log "WARNING: Shell '$shell' not in /etc/shells/ -- proceeding anyway"
  fi

  # Check if a user exists
  if id "$username" &>/dev/null; then
    log "$username exists"
  else 
    log "$username does not exist"
  fi

  #Update an existing user's shell
  if id "$username" &>/dev/null; then
    sudo usermod -s "$shell" "$username"
    log "updated $username with the shell $shell"

  #Create a user with a home directory and specific shell
  else
    sudo useradd -m -s "$shell" "$username"
    log "created user with the name $username and shell $shell"
  fi

  # Check if a group exists, creates it if it doesnt
  if getent group "$groupname" >/dev/null; then
    log "group '$groupname' exists"
  else
    sudo groupadd "$groupname"
    log "created group '$groupname'"
  fi


  # Add a user to a group (supplementary, non-destructive)
  sudo usermod -aG "$groupname" "$username" && log "$username added to $groupname"

  # Verify membership
  groups "$username"

  # Create home directory if it doesn't exist
  if [ ! -d "/home/$username" ] && sudo mkdir -p "/home/$username"; then
	log "created home directory for $username"
  else
	log "$username home directory already exists"
  fi

  # Set correct ownership and permissions
  sudo chown "$username":"$username" "/home/$username"
  sudo chmod 700 "/home/$username"
  log "set $username home directory ownership and permissions"

  # Create project directory if it does not exist
  if [ ! -d "/opt/projects/$username" ] && sudo  mkdir -p "/opt/projects/$username"; then
	log "created project directory for $username"
  else
	log "$username project directory already exists"
  fi

  #set correct ownership and permissions
  sudo chown "$username":"$groupname" "/opt/projects/$username"
  sudo chmod 750 "/opt/projects/$username"
  log "set $username project directory ownership and permissions"

done < "$INPUT_FILE"

log "user onboarding process -- complete"
echo "onboarding process complete check $LOG_FILE for details"
