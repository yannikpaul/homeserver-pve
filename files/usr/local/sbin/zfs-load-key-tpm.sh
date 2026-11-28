#!/bin/sh
set -e
KEY="$CREDENTIALS_DIRECTORY/zfs-key"
for ds in rpool/data tank; do
  if [ "$(zfs get -H -o value keystatus "$ds")" != "available" ]; then
    zfs load-key -L "file://$KEY" "$ds"
  fi
done
