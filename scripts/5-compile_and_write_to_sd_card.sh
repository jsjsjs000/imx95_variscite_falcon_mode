#!/bin/bash

# sd_card=/dev/sdc
kernel_yocto=$1
normal_falcon=$2
sd_card=$3
sd_card_root=$4

# remove last slash
sd_card_root="${sd_card_root%%/}"

default="\e[0m"
red="\e[31m"
yellow="\e[33m"

function help_and_exit
{
	echo "usage:"
	echo "./scripts/5-compile_and_write_to_sd_card.sh [kernel|yocto] [normal|falcon] sd_card_device"
	echo "  sd_card_device - /dev/mmcblk0 or /dev/sdx"
	echo "  type           - 'lsblk -e7' to list SD card devices"
	exit
}

cd ~/imx95-var-dart-bootloader/uboot-imx

source /opt/fsl-imx-xwayland/6.18-wrynose/environment-setup-armv8-2a-poky-linux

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


ls -lh spl/u-boot-spl.bin u-boot.bin


cd ~/imx95-var-dart-bootloader/imx-atf
source /opt/fsl-imx-xwayland/6.18-wrynose/environment-setup-armv8-2a-poky-linux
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
cp -v ~/imx95-var-dart-linux/arch/arm64/boot/dts/freescale/imx95-var-dart-sonata-m7-falcon-sdcard.dtb \
    iMX95/imx95-var-dart-sonata-m7-falcon-sdcard-kernel-fixed.dtb

make SOC=iMX95 \
     REV=B0 \
     OEI=YES \
     LPDDR_TYPE=lpddr5 \
     LPDDR_FUNC=train \
     KERNEL_DTB_FIXED=imx95-var-dart-sonata-m7-falcon-sdcard-kernel-fixed.dtb \
     u-boot-atf-container.img \
     kernel-atf-dtb-container.img \
     flash_a55_no_uboot || {
	echo -e "${red}Error: Compile mk-image.${default}"
	exit 1
}

  
ls -lh iMX95/flash.bin \
       iMX95/u-boot-atf-container.img \
       iMX95/kernel-atf-dtb-container.img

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


cd ~/imx95-var-dart-bootloader/imx-mkimage

make SOC=iMX95 \
    REV=B0 \
    OEI=YES \
    LPDDR_TYPE=lpddr5 \
    LPDDR_FUNC=train \
    M7_IMG=m7_image.bin \
    KERNEL_DTB_FIXED=imx95-var-dart-sonata-m7-falcon-sdcard-kernel-fixed.dtb \
    u-boot-atf-container.img \
    kernel-atf-dtb-container.img \
    flash_all_no_uboot || {
	echo -e "${red}Error: Compile mk-image.${default}"
	exit 1
}


cd ~/imx95-var-dart-bootloader/imx-mkimage

ls -lh \
    iMX95/flash.bin \
    iMX95/u-boot-atf-container.img \
    iMX95/kernel-atf-dtb-container.img \
    iMX95/m7_image.bin \
    iMX95/m33_image.bin \
    iMX95/bl31.bin

# test
# ./mkimage_imx8 -soc IMX9 -cntr_version 2 -parse iMX95/flash.bin
# ./mkimage_imx8 -soc IMX9 -cntr_version 2 -parse iMX95/u-boot-atf-container.img
# ./mkimage_imx8 -soc IMX9 -cntr_version 2 -parse iMX95/kernel-atf-dtb-container.img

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
sudo cp ~/imx95-var-dart-bootloader/imx-mkimage/iMX95/u-boot-atf-container.img ${sd_card_root}
sudo cp ~/imx95-var-dart-bootloader/imx-mkimage/iMX95/kernel-atf-dtb-container.img ${sd_card_root}

sync
umount ${sd_card}p1

sudo dd if=iMX95/flash.bin of=${sd_card} bs=1K seek=32 conv=fsync status=progress

echo "ok"
