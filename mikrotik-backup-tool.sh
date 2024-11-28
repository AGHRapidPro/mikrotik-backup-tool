#!/bin/sh

# this script is supposed to run continuosly in the background
# so it's best to be invoked at server startup

# device info
router=MikroTik # additional name used in the name of the created backup files
admin= # administrator account name
key= # key used for authentication
hostname= # hostname of the device, if no hostname is present an IP of the device is also acceptable

# filesystem info
backup_dir="/backups/${router}" # Directory to store backups (make sure the script has access to it)
log_file="/var/log/backup-tool-${router}" # Directory to store backups

# Ensure the backup directory exists
mkdir -p "$backup_dir"

# Function to create a backup with a timestamp
create_backup() {
  # create backup on the device
  ssh ${admin}@${hostname} "system backup save name=tmp" -i ${key}

  # copy the backup over
  scp ${admin}@${hostname}:/tmp.backup tmp.backup -i ${key}

  if [[ ! -f "tmp.backup" ]]; then
    echo "[ERROR] Backup was not copied from the device!" >> ${log_file}
    return 1
  fi

  # remove from backup file from device
  ssh ${admin}@${hostname} "file remove tmp.backup" -i ${key}

  local suffix="$1"  # Suffix to indicate the type of backup (hourly,daily,weekly,monthly)

  # Get the current Unix timestamp
  local timestamp=$(date +%Y-%m-%dT%H:%M:%S)
  
  # Define the backup file name (e.g., {year}-{month}-{day}T{time}.backup)
  local backup_file="${backup_dir}/${router}-${hostname}-${timestamp}-${suffix}.backup"
  
  # Copy the source file to the backup file
  cp "tmp.backup" "$backup_file"
  
  echo "Created ${suffix} backup: $backup_file" >> $log_file
}

cleanup_backups() {
  # Clean up 2-hour backups that are older than 24 hours (1440 minutes)
  find "$backup_dir" -type f -name "${router}-${hostname}-*-hourly.backup" -mmin +1440 -exec rm -f {} \;

  # Clean up 24-hour backups that are older than 7 days (10080 minutes)
  find "$backup_dir" -type f -name "${router}-${hostname}-*-daily.backup" -mmin +10080 -exec rm -f {} \;

  # Clean up weekly backups that are older than 1 month (43200 minutes)
  find "$backup_dir" -type f -name "${router}-${hostname}-*-weekly.backup" -mmin +43200 -exec rm -f {} \;

  # Clean up monthly backups that are older than 1 year (525600 minutes)
  find "$backup_dir" -type f -name "${router}-${hostname}-*-monthly.backup" -mmin +525600 -exec rm -f {} \;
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
