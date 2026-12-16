#!/bin/bash

# -------------------- Set variables --------------------
toolchain_source=/opt/fslc-xwayland/4.0/environment-setup-armv8a-fslc-linux
toolchain_sysroot=/opt/fslc-xwayland/4.0/sysroots/armv8a-fslc-linux

yocto_dir=~/var-fsl-yocto
yocto_source='setup-environment build_xwayland'
# yocto_kernel_dir=${yocto_dir}/build/tmp/work/phyboard_pollux_imx8mp_3-phytec-linux/linux-imx/5.15.71-r0.0/linux-imx-5.15.71/arch/arm64/boot  # tested for devtool modify -x linux-imx linux-imx
# yocto_kernel=${yocto_kernel_dir}/Image

kernel_dir=~/imx8mp-var-dart-linux

ddr_firmware=firmware-imx-8.18

device_tree_original=imx8mp-var-dart-dt8mcustomboard
device_tree_sdcard=imx8mp-var-dart-dt8mcustomboard-falcon-sdcard
device_tree_emmc=imx8mp-var-dart-dt8mcustomboard-falcon-emmc
device_tree_out=imx8mp-var-dart-dt8mcustomboard-falcon

# device_tree_original=imx8mp-variscite-dart-pco-sko
# device_tree_sdcard=imx8mp-variscite-dart-pco-sko-falcon-sdcard
# device_tree_emmc=imx8mp-variscite-dart-pco-sko-falcon-emmc
# device_tree_out=imx8mp-variscite-dart-pco-sko-falcon

# ----------------------------------------
# lsblk -e7  # list SD cards
# sdcard=/dev/mmcblk0  # PCO laptop internal SD card reader
# sdcard=/dev/sda      # PCO laptop external SD card reader
# sdcard=/dev/sdc      # jarsulk home PC

# ----------------------------------------
default="\e[0m"
red="\e[31m"
yellow="\e[33m"
kernel_yocto=$1
normal_falcon=$2
sdcard=$3

function help_and_exit
{
	echo "usage:"
	echo "./scripts/5-compile_and_write_to_sd_card.sh [kernel|yocto] [normal|falcon] sd_card_device"
	echo "  sd_card_device - /dev/mmcblk0 or /dev/sdx"
	echo "  type           - 'lsblk -e7' to list SD card devices"
	exit
}

if [ "$#" -ne 3 ]; then help_and_exit; fi
if [[ "${kernel_yocto}" != "kernel" && "${kernel_yocto}" != "yocto" ]]; then help_and_exit; fi
if [[ "${normal_falcon}" != "normal" && "${normal_falcon}" != "falcon" ]]; then help_and_exit; fi

if [ ! -f "${toolchain_source}" ]; then
	echo -e "${red}Error: BSP toolchain not exists:\n${toolchain_source}\nSet toolchain_source variable.${default}"
	exit 1
fi
if [ ! -d "${toolchain_sysroot}" ]; then
	echo -e "${red}Error: BSP toolchain folder not exists:\n${toolchain_sysroot}\nSet toolchain_sysroot variable.${default}"
	exit 1
fi

if [[ "${kernel_yocto}" == "yocto" && (! -d "${yocto_dir}") ]]; then
	echo -e "${red}Error: Folder '${yocto_dir}' not found.${default}"
	exit 1
fi
if [[ "${kernel_yocto}" == "yocto" && (! -f "${yocto_dir}/${yocto_source}") ]]; then
	echo -e "${red}Error: File '${yocto_dir}/${yocto_source}' not found.${default}"
	exit 1
fi

if [ ! -d "${firmware}/" ]; then
	echo -e "${red}Error: Folder '${firmware}/' not found.${default}"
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
echo -e "toolchain sysroot = ${toolchain_sysroot}"
echo -e "${default}"
lsblk -e7
echo

sleep 2

# Variscite SDK toolchain
source ${toolchain_source}
set sysroot ${toolchain_sysroot}

echo "-------------------- ATF --------------------"
cd imx-atf/

# make distclean
make -j $(nproc --all) PLAT=imx8mp LDFLAGS= bl31 || {
	echo -e "${red}Error: Compile imx-atf.${default}"
	exit 1
}
if [ ! -f build/imx8mp/release/bl31.bin ]; then
	echo -e "${red}Error: File imx-atf/build/imx8mp/release/bl31.bin not exists.${default}"
	exit 1
else
	echo -e "${yellow}"
	ls -al build/imx8mp/release/bl31.bin
	echo -e "${default}"
fi

cp build/imx8mp/release/bl31.bin ../imx-boot-tools/  # 1
cd ..

echo "-------------------- U-boot --------------------"
# Device Tree:
# code arch/arm/dts/imx8mp-var-dart-dt8mcustomboard.dts
# code arch/arm/dts/imx8mp-var-dart.dtsi
# code arch/arm/dts/imx8mp.dtsi
cd uboot-imx/
make distclean  # 4
make imx8mp_var_dart_defconfig
make -j $(nproc --all) || {
	echo -e "${red}Error: Compile uboot-imx.${default}"
	exit 1
}

if [ ! -f u-boot.bin ]; then
	echo -e "${red}Error: File u-boot.bin not exists.${default}"
	exit 1
fi
if [ ! -f spl/u-boot-spl.bin ]; then
	echo -e "${red}Error: File spl/u-boot-spl.bin not exists.${default}"
	exit 1
fi

# cp u-boot*.bin imx-boot-tools/imx-mkimage/iMX8M/  # 5
# cp spl/u-boot-spl*.bin imx-boot-tools/imx-mkimage/iMX8M/
# cp arch/arm/dts/${device_tree_original}.dtb imx-boot-tools/imx-mkimage/iMX8M/  # 6
# cp tools/mkimage imx-boot-tools/imx-mkimage/iMX8M/mkimage_uboot  # 7

cd ..

echo "-------------------- mkimage --------------------"
# Copy U-Boot binaries
cp imx-mkimage/iMX8M/soc.mak imx-boot-tools/  # 8

cd imx-boot-tools/
cp ../uboot-imx/tools/mkimage mkimage_uboot
cp ../uboot-imx/u-boot.bin .
cp ../uboot-imx/u-boot-nodtb.bin ../uboot-imx/spl/u-boot-spl.bin \
    ../uboot-imx/arch/arm/dts/imx8mp-var-dart-dt8mcustomboard.dtb \
		../uboot-imx/arch/arm/dts/imx8mp-var-som-symphony.dtb .

make -f soc.mak SOC=iMX8MP SOC_DIR=imx-boot-tools \
		dtbs=${device_tree_original}.dtb \
		MKIMG=./mkimage_imx8 PAD_IMAGE=./pad_image.sh \
		CC=gcc OUTIMG=imx-boot-sd.bin flash_evk || {
	echo -e "${red}Error: Compile mk-image.${default}"
	exit 1
}

if [ "${normal_falcon}" == "falcon" ]; then
	make -f soc.mak SOC=iMX8MP SOC_DIR=imx-boot-tools \
			dtbs=${device_tree_original}.dtb \
			MKIMG=./mkimage_imx8 PAD_IMAGE=./pad_image.sh \
			CC=gcc OUTIMG=imx-boot-sd.bin flash_evk_falcon || {
		echo -e "${red}Error: Compile mk-image.${default}"
		exit 1
	}
fi
cd ..

if [ ! -f imx-boot-tools/imx-boot-sd.bin ]; then
	echo -e "${red}Error: File imx-boot-tools/imx-boot-sd.bin not exists.${default}"
	exit 1
else
	echo -e "${yellow}"
	ls -al imx-boot-tools/imx-boot-sd.bin
	echo -e "${default}"
fi

if [ "${kernel_yocto}" == "kernel" ]; then
	echo "-------------------- Linux Kernel standalone --------------------"
	cd ${kernel_dir}/
	if [ ! -f .config ]; then
		make imx8_var_defconfig
	fi

	make -j $(nproc --all) all
	if [ ! -f arch/arm64/boot/Image ]; then
		echo -e "${red}Error: File 'arch/arm64/boot/Image' not exists.${default}"
		exit 1
	fi

	cd -
	# cp ${kernel_dir}/arch/arm64/boot/Image imx-boot-tools/imx-mkimage/iMX8M/
	cp ${kernel_dir}/arch/arm64/boot/Image imx-boot-tools/
fi

# not tested:
# if [ "${kernel_yocto}" == "yocto" ]; then
# 	echo "-------------------- Linux Kernel from Yocto --------------------"
# 	if [ ! -f ${yocto_kernel} ]; then
# 		echo -e "${red}Error: File '${yocto_kernel}' not exists.${default}"
# 		exit 1
# 	fi
# 	cp ${yocto_kernel} imx-mkimage/iMX8M/
# fi

echo "-------------------- copy flash.bin to SD card --------------------"
sudo dd if=imx-boot-tools/imx-boot-sd.bin of=${sdcard} bs=1k seek=32 conv=fsync; sync
sudo cp imx-boot-tools/imx-boot-sd.bin /media/$USER/root/boot/

if [ "${normal_falcon}" == "normal" ]; then
	cp imx-boot-tools/imx-boot-sd.bin flash_normal.bin
fi
if [ "${normal_falcon}" == "falcon" ]; then
	cp imx-boot-tools/imx-boot-sd.bin flash_falcon.bin
fi

if [ "${normal_falcon}" == "falcon" ]; then
	echo -e "-------------------- Device Tree to SD card --------------------"
	if [ "${kernel_yocto}" == "kernel" ]; then
		if [ ! -f ${kernel_dir}/arch/arm64/boot/dts/freescale/${device_tree_sdcard}.dtb ]; then
			echo -e "${red}Error: File '${device_tree_sdcard}.dtb' not exists.${default}"
			exit 1
		fi
		sudo cp ${kernel_dir}/arch/arm64/boot/dts/freescale/${device_tree_sdcard}.dtb /media/$USER/root/boot/${device_tree_sdcard}.dtb
		sudo cp ${kernel_dir}/arch/arm64/boot/dts/freescale/${device_tree_sdcard}.dtb /media/$USER/root/boot/${device_tree_out}.dtb

		if [ ! -f ${kernel_dir}/arch/arm64/boot/dts/freescale/${device_tree_emmc}.dtb ]; then
			echo -e "${red}Error: File '${device_tree_emmc}.dtb' not exists.${default}"
			exit 1
		fi
		sudo cp ${kernel_dir}/arch/arm64/boot/dts/freescale/${device_tree_emmc}.dtb /media/$USER/root/boot/${device_tree_emmc}.dtb
	fi
# not tested:
# 	if [ "${kernel_yocto}" == "yocto" ]; then
# 		if [ ! -f ${yocto_kernel_dir}/dts/freescale/${device_tree_sdcard}.dtb ]; then
# 			echo -e "${red}Error: File '${device_tree_sdcard}.dtb' not exists.${default}"
# 			exit 1
# 		fi
# 		sudo cp ${yocto_kernel_dir}/dts/freescale/${device_tree_sdcard}.dtb /media/$USER/root/boot/${device_tree_out}.dtb

# 		if [ ! -f ${yocto_kernel_dir}/dts/freescale/${device_tree_emmc}.dtb ]; then
# 			echo -e "${red}Error: File '${device_tree_emmc}.dtb' not exists.${default}"
# 			exit 1
# 		fi
# 		sudo cp ${yocto_kernel_dir}/dts/freescale/${device_tree_emmc}.dtb /media/$USER/root/boot/${device_tree_out}.dtb
# 	fi

	echo "-------------------- u-boot.itb to SD card --------------------"
	if [ ! -f imx-boot-tools/u-boot.itb ]; then
		echo -e "${red}Error: File imx-boot-tools/u-boot.itb not exists.${default}"
		exit 1
	fi
	sudo cp imx-boot-tools/u-boot.itb /media/$USER/root/boot

	echo "-------------------- FIT image contains the ATF and the kernel Image --------------------"
	cd imx-boot-tools/

	if [ ! -f Image ]; then
		echo -e "${red}Error: File 'imx-boot-tools/Image' not exists.${default}"
		exit 1
	fi

	chmod +x ../imx-mkimage/mkimage_fit_atf_kernel.sh
	ATF_LOAD_ADDR=0x00970000 KERNEL_LOAD_ADDR=0x40200000 ../imx-mkimage/mkimage_fit_atf_kernel.sh > Image.its

	echo "-------------------- FIT binary --------------------"
	./mkimage_uboot -E -p 0x3000 -f Image.its Image.itb
	# sudo cp Image.itb /media/$USER/root/boot

	echo "-------------------- Flattened Device Tree --------------------"
	mkimage -A arm64 -O linux -T kernel -C none -a 0x43FFFFC0 -e 0x44000000 -n "Linux kernel" -d Image uImage
	sudo cp uImage /media/$USER/root/boot/uImage
	sudo cp bl31.bin /media/$USER/root/boot/bl31.bin

	cd ..
fi

echo "-------------------- Output files --------------------"

ls -al imx-boot-tools/imx-boot-sd.bin
ls -al imx-atf/build/imx8mp/release/bl31.bin
ls -al imx-boot-tools/u-boot.itb
if [ "${normal_falcon}" == "falcon" ]; then
	ls -al imx-boot-tools/Image.its
	ls -al imx-boot-tools/Image.itb
fi
ls -al uboot-imx/spl/u-boot-spl*.bin

ls -al imx-boot-tools/bl31.bin
ls -al imx-atf/build/imx8mp/release/bl31.bin
