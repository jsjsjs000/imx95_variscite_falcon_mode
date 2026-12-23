#!/bin/bash

toolchain_source=/opt/fsl-imx-xwayland/6.18-wrynose/environment-setup-armv8-2a-poky-linux
device_tree=imx95-var-dart-sonata-m7-falcon.dtb
device_tree_sdcard=imx95-var-dart-sonata-m7-falcon-sdcard.dtb
device_tree_emmc=imx95-var-dart-sonata-m7-falcon-emmc.dtb

kernel_yocto=$1
normal_falcon=$2
sd_card=$3
sd_card_root=$4

# remove last slash
sd_card_root="${sd_card_root%%/}"

default="\e[0m"
red="\e[31m"
yellow="\e[33m"
green="\e[32m"

function help_and_exit
{
	echo "usage:"
	echo "./scripts/5-compile_and_write_to_sd_card.sh [kernel|yocto] [normal|falcon] sd_card_device sd_rootfs"
	echo "  sd_card_device - /dev/mmcblk0 or /dev/sdx"
	echo "  sd_rootfs      - /media/\$USER/root"
	echo "  type           - 'lsblk -e7' to list SD card devices"
	exit
}

if [ "$#" -ne 4 ]; then help_and_exit; fi

if [ ! -f "${toolchain_source}" ]; then
	echo -e "${red}Error: BSP toolchain not exists:\n${toolchain_source}\nSet toolchain_source variable.${default}"
	exit 1
fi

if [ ! -d "imx-atf/" ]; then
	echo -e "${red}Error: Folder 'imx-atf/' not found.${default}"
	exit 1
fi
if [ ! -d "imx-mkimage/" ]; then
	echo -e "${red}Error: Folder 'imx-mkimage/' not found.${default}"
	exit 1
fi
if [ ! -d "uboot-imx/" ]; then
	echo -e "${red}Error: Folder 'uboot-imx/' not found.${default}"
	exit 1
fi

if [[ "${kernel_yocto}" == "kernel" && ! -d "${kernel_dir}/" ]]; then
	echo -e "${red}Error: Folder '${kernel_dir}/' not found.${default}"
	exit 1
fi
if [[ "${kernel_yocto}" == "yocto" && ! -f ${yocto_kernel} ]]; then
	echo -e "${red}Error: File '${yocto_kernel}' not exists.${default}"
	exit 1
fi

if [ -z "${USER}" ]; then
	echo -e "${red}Error: Variable 'USER' not defined in script.${default}"
	exit 1
fi

if grep "${sdcard}" /etc/mtab > /dev/null 2>&1; then
	echo -n ""
else
	lsblk -e7
	echo -e "\n${red}Error: SD card '${sdcard}' not found in devices.${default}"
	exit 1
fi

clear
echo -e "${yellow}USER = $USER"
echo -e "sdcard = $sdcard"
echo -e "toolchain source = ${toolchain_source}"
echo -e "${default}"
lsblk -e7
echo

sleep 2

echo "-------------------- U-boot --------------------"
cd ~/imx95-var-dart-bootloader/uboot-imx
source ${toolchain_source}
make imx95_var_dart_defconfig
make olddefconfig

make clean
env \
    -u CFLAGS \
    -u CPPFLAGS \
    -u CXXFLAGS \
    -u LDFLAGS \
    -u CPATH \
    -u C_INCLUDE_PATH \
    -u CPLUS_INCLUDE_PATH \
    -u LIBRARY_PATH \
    -u PKG_CONFIG_SYSROOT_DIR \
    -u PKG_CONFIG_PATH \
    -u PKG_CONFIG_LIBDIR \
    PATH="/usr/bin:/bin:$PATH" \
    make -j"$(nproc)" \
    HOSTCC=/usr/bin/gcc \
    HOSTCXX=/usr/bin/g++ \
    PKG_CONFIG=/usr/bin/pkg-config || {
	echo -e "${red}Error: Compile u-boot.${default}"
	exit 1
}

echo
ls -lh spl/u-boot-spl.bin u-boot.bin
echo

echo "-------------------- ATF --------------------"
cd ~/imx95-var-dart-bootloader/imx-atf
source ${toolchain_source}
unset CFLAGS
unset LDFLAGS
unset AS
unset LD
make PLAT=imx95 bl31

cp -v build/imx95/release/bl31.bin ../imx-mkimage/iMX95/bl31.bin

cd ~/imx95-var-dart-bootloader/imx-mkimage
cp -v ../uboot-imx/u-boot.bin iMX95/
cp -v ../uboot-imx/spl/u-boot-spl.bin iMX95/
cp -v ~/imx95-var-dart-linux/arch/arm64/boot/Image iMX95/Image

# Copy M7 program
cp ~/imx95_m7_variscite_freertos_hello/armgcc/debug/freertos_hello.bin \
    ~/imx95-var-dart-bootloader/imx-mkimage/iMX95/m7_image.bin

# System Manager on M33
cd ~/imx95-var-dart-bootloader/imx-sm
export SM_CROSS_COMPILE=/opt/arm-gnu-toolchain-14.2.rel1-x86_64-arm-none-eabi/bin/arm-none-eabi-
make -j"$(nproc)" config=other/dart-mx95-m7deb cfg || {
	echo -e "${red}Error: Compile SM cfg.${default}"
	exit 1
}

make -j"$(nproc)" config=other/dart-mx95-m7deb img || {
	echo -e "${red}Error: Compile SM img.${default}"
	exit 1
}

cp build/other/dart-mx95-m7deb/m33_image.bin ../imx-mkimage/iMX95/m33_image.bin

echo "-------------------- mkimage --------------------"
cd ~/imx95-var-dart-bootloader/imx-mkimage

make SOC=iMX95 \
    REV=B0 \
    OEI=YES \
    LPDDR_TYPE=lpddr5 \
    LPDDR_FUNC=train \
    M7_IMG=m7_image.bin \
    u-boot-atf-container.img \
    kernel-atf-dtb-container.img \
    flash_all_no_uboot || {
	echo -e "${red}Error: Compile mk-image.${default}"
	exit 1
}

echo "-------------------- Output files --------------------"
ls -lh \
    iMX95/bl31.bin \
    iMX95/flash.bin \
    iMX95/kernel-atf-dtb-container.img \
    iMX95/m33_image.bin \
    iMX95/m7_image.bin \
    iMX95/u-boot-atf-container.img

# tests
# ./mkimage_imx8 -soc IMX9 -cntr_version 2 -parse iMX95/flash.bin
# ./mkimage_imx8 -soc IMX9 -cntr_version 2 -parse iMX95/u-boot-atf-container.img
# ./mkimage_imx8 -soc IMX9 -cntr_version 2 -parse iMX95/kernel-atf-dtb-container.img

echo "-------------------- Copy to SD card --------------------"
# test SD card
if [ ! -b "$sd_card" ]; then
	echo -e "${red}ERROR: $sd_card is not a block device!${default}"
	exit 1
fi

if [ -e "${sd_card_root}1" ]; then
	echo -e "${red}ERROR: ${sd_card_root}1 already exists! Aborting.${default}"
	exit 1
fi

# copy to SD card
sudo cp -v ~/imx95-var-dart-bootloader/imx-mkimage/iMX95/u-boot-atf-container.img ${sd_card_root}/boot/
sudo cp -v ~/imx95-var-dart-bootloader/imx-mkimage/iMX95/kernel-atf-dtb-container.img ${sd_card_root}/boot/
sudo cp -v ~/imx95-var-dart-bootloader/imx-mkimage/iMX95/flash-normal.bin ${sd_card_root}/boot/flash-normal.bin
sudo cp -v ~/imx95-var-dart-bootloader/imx-mkimage/iMX95/flash.bin ${sd_card_root}/boot/flash-falcon.bin

sudo cp -v ~/imx95-var-dart-linux/arch/arm64/boot/dts/freescale/${device_tree_sdcard} ${sd_card_root}/boot/
sudo cp -v ~/imx95-var-dart-linux/arch/arm64/boot/dts/freescale/${device_tree_emmc} ${sd_card_root}/boot/
sudo cp -v ~/imx95-var-dart-linux/arch/arm64/boot/dts/freescale/${device_tree_sdcard} ${sd_card_root}/boot/${device_tree}

echo "-------------------- Unmount SD card --------------------"
sync
umount ${sd_card}1  2>/dev/null  # for /dev/mmcblkXp1
umount ${sd_card}p1 2>/dev/null  # for /dev/sdX1

sudo dd if=iMX95/flash.bin of=${sd_card} bs=1K seek=32 conv=fsync status=progress
sync

echo -e "${green}ok - SD card unmounted${default}"
