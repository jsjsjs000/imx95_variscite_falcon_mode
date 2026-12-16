#!/bin/bash

default="\e[0m"
red="\e[31m"
yellow="\e[33m"

function help_and_exit
{
	echo "usage:"
	echo "./scripts/4-apply_linux_kernel_patch.sh kernel_dir"
	echo "  kernel_dir - ~/imx95-var-dart-linux/"
	exit 1
}

script_path=$0
kernel_dir=$1

# test exists script file
if [ ! -f "$script_path" ]; then
	echo -e "${red}File $script_path not exists${default}"
	exit 1
fi

# test kernel_dir variable
if [ -z "$kernel_dir" ]; then
	help_and_exit
	exit 1
fi

# test kernel_dir folder
if [ ! -d "${kernel_dir}" ]; then
	echo -e "${red}Error: Folder '${kernel_dir}' not found.${default}"
	exit 1
fi

script_dir="$(dirname "$script_path")"
patch_dir="${script_dir/scripts/patches}"

# apply Kernel patch
echo "-------------------- Apply Kernel patch --------------------"
patch=${patch_dir}/0001-falcon-mode-variscite-imx95-linux-imx.patch
echo ${patch}
git -C ${kernel_dir} apply ${patch}

# modify arch/arm64/boot/dts/freescale/Makefile
echo
echo "------------ Modify arch/arm64/boot/dts/freescale/Makefile ------------"
grep -qF 'imx95-var-dart-sonata-m7-falcon-emmc.dtb' \
    ${kernel_dir}/arch/arm64/boot/dts/freescale/Makefile || \
    printf 'dtb-$(CONFIG_ARCH_MXC) += imx95-var-dart-sonata-m7-falcon-emmc.dtb' >> \
    ${kernel_dir}/arch/arm64/boot/dts/freescale/Makefile

grep -qF 'imx95-var-dart-sonata-m7-falcon-sdcard.dtb' \
    ${kernel_dir}/arch/arm64/boot/dts/freescale/Makefile || \
    printf 'dtb-$(CONFIG_ARCH_MXC) += imx95-var-dart-sonata-m7-falcon-sdcard.dtb' >> \
    ${kernel_dir}/arch/arm64/boot/dts/freescale/Makefile
