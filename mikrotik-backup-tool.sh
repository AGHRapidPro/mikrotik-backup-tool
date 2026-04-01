#!/bin/sh

# this script is supposed to run continuosly in the background
# so it's best to be invoked at server startup

# device info
#ROUTER=MikroTik # additional name used in the name of the created backup files
#ROUTER_USERNAME= # ROUTER_USERNAMEistrator account name
#PRIVATE_KEY_PATH= # PRIVATE_KEY_PATH used for authentication
#ROUTER_HOSTNAME= # ROUTER_HOSTNAME of the device, if no ROUTER_HOSTNAME is present an IP of the device is also acceptable

# filesystem info
BACKUP_DIR="backups/${ROUTER}" # Directory to store backups (make sure the script has access to it)
LOG_FILE="/var/log/backup-tool-${ROUTER}" # Directory to store backups

# Ensure the backup directory exists
mkdir -p "$BACKUP_DIR"

# Function to create a backup with a timestamp
create_backup() {
  # create backup on the device
  ssh -o "StrictHostKeyChecking no" -i ${PRIVATE_KEY_PATH} ${ROUTER_USERNAME}@${ROUTER_HOSTNAME} "system backup save name=tmp"

  # copy the backup over
  scp -o "StrictHostKeyChecking no" -i ${PRIVATE_KEY_PATH} ${ROUTER_USERNAME}@${ROUTER_HOSTNAME}:/tmp.backup tmp.backup

  if [[ ! -f "tmp.backup" ]]; then
    echo "[ERROR] Backup was not copied from the device!" >> ${LOG_FILE}
    return 1
  fi

	  # remove from backup file from device
	  ssh -o "StrictHostKeyChecking no" -i ${PRIVATE_KEY_PATH} ${ROUTER_USERNAME}@${ROUTER_HOSTNAME} "file remove tmp.backup"

  local suffix="$1"  # Suffix to indicate the type of backup (hourly,daily,weekly,monthly)

  # Get the current Unix timestamp
  local timestamp=$(date +%Y-%m-%dT%H:%M:%S)

  # Define the backup file name (e.g., {year}-{month}-{day}T{time}.backup)
  local backup_file="${BACKUP_DIR}/${ROUTER}-${ROUTER_HOSTNAME}-${timestamp}-${suffix}.backup"

  # Copy the source file to the backup file
  cp "tmp.backup" "$backup_file"

  echo "Created ${suffix} backup: $backup_file" >> $LOG_FILE
}

cleanup_backups() {
  # Clean up 2-hour backups that are older than 24 hours (1440 minutes)
  find "$BACKUP_DIR" -type f -name "${ROUTER}-${ROUTER_HOSTNAME}-*-hourly.backup" -mmin +1440 -exec rm -f {} \;

  # Clean up 24-hour backups that are older than 7 days (10080 minutes)
  find "$BACKUP_DIR" -type f -name "${ROUTER}-${ROUTER_HOSTNAME}-*-daily.backup" -mmin +10080 -exec rm -f {} \;

  # Clean up weekly backups that are older than 1 month (43200 minutes)
  find "$BACKUP_DIR" -type f -name "${ROUTER}-${ROUTER_HOSTNAME}-*-weekly.backup" -mmin +43200 -exec rm -f {} \;

  # Clean up monthly backups that are older than 1 year (525600 minutes)
  find "$BACKUP_DIR" -type f -name "${ROUTER}-${ROUTER_HOSTNAME}-*-monthly.backup" -mmin +525600 -exec rm -f {} \;
}

# Loop to create backups
while true; do
  # Create a 2-hour backup (suffix "hourly")
  create_backup "hourly"

  # Create a daily backup every 24 hours (suffix "daily")
  if [[ $(date +%H) == "00" && $(date +%M) == "00" ]]; then
  	create_backup "daily"
  fi

  # Create a weekly backup every 7 days (suffix "weekly")
  if [[ $(date +%u) == "1" && $(date +%H) == "00" && $(date +%M) == "00" ]]; then
  	create_backup "weekly"
  fi

  # Create a monthly backup on the first day of the month (suffix "monthly")
  if [[ $(date +%d) == "01" && $(date +%H) == "00" && $(date +%M) == "00" ]]; then
  	create_backup "monthly"
  fi

  # Clean up old backups
  cleanup_backups

  # Sleep for 2 hours (7200 seconds) before the next backup
  sleep 7200
done
