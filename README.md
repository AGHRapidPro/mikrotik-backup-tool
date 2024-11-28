# MikroTik Backup Tool

This is a scipt which create backups from a mikrotik device by connecting to it via SSH, and copying over the created backup to a server.


It has implemented backup retention divided into:
* hourly
* daily
* weekly
* monthly


it's supposed to be run in the background, so it's best if it's envoked at startup.
The script itself has fields **which have to be filled** in order for the script to work.
