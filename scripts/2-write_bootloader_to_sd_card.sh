default="\e[0m"
red="\e[31m"
yellow="\e[33m"

function help_and_exit
{
	echo "usage:"
	echo "./scripts/2-write_bootloader_to_sd_card.sh sd_card_device"
	echo "  sd_card_device - /dev/mmcblk0 or /dev/sdx"
	exit 1
}

sd_card=$1

# test sd_card variable
if [ -z "$sd_card" ]; then
	help_and_exit
	exit 1
fi

# test SD card
if [ ! -b "$sd_card" ]; then
	echo -e "${red}ERROR: $sd_card is not a block device!${default}"
	exit 1
fi

if [ -z "imx-mkimage/iMX95/flash-normal.bin" ]; then
	echo -e "${red}Bootloader file imx-mkimage/iMX95/flash-normal.bin not exists.${default}"
	exit 1
fi

sudo dd if=imx-mkimage/iMX95/flash-normal.bin of=${sd_card} bs=1k seek=32 conv=fsync
sync

umount /media/$USER/boot 2>/dev/null
umount /media/$USER/root
