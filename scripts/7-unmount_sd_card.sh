#!/bin/bash

echo "-------------------- Unmount SD card --------------------"
sync
umount /media/$USER/boot 2>/dev/null
umount /media/$USER/root
echo

echo "-------------------- Mounted devices list (e.g. SD cards) --------------------"
ls /media/$USER/
