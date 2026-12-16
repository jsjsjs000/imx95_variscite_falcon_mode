#!/bin/bash

default="\e[0m"
red="\e[31m"
yellow="\e[33m"

script_path=$0

# test exists script file
if [ ! -f "$script_path" ]; then
	echo -e "${red}File $script_path not exists${default}"
	exit 1
fi

# test imx-atf/ folder
if [ ! -d "imx-atf/" ]; then
	echo -e "${red}Error: Folder 'imx-atf/' not found.${default}"
	exit 1
fi

# test imx-mkimage/ folder
if [ ! -d "imx-mkimage/" ]; then
	echo -e "${red}Error: Folder 'imx-mkimage/' not found.${default}"
	exit 1
fi

# test uboot-imx/ folder
if [ ! -d "uboot-imx/" ]; then
	echo -e "${red}Error: Folder 'uboot-imx/' not found.${default}"
	exit 1
fi

script_dir="$(dirname "$script_path")"
patch_dir="${script_dir/scripts/patches}"

# apply imx-atf/ patch
echo "-------------------- Apply imx-atf patch --------------------"
patch=${patch_dir}/0001-falcon-mode-variscite-imx95-atf.patch
echo ${patch}
git -C imx-atf/ apply ${patch}

# apply imx-mkimage/ patch
echo
echo "-------------------- Apply imx-mkimage patch --------------------"
patch=${patch_dir}/0001-falcon-mode-variscite-imx95-mkimage.patch
echo ${patch}
git -C imx-mkimage/ apply ${patch}

# apply uboot-imx/ patch
echo
echo "-------------------- Apply uboot-imx patch --------------------"
patch=${patch_dir}/0001-falcon-mode-variscite-imx95-u-boot.patch
echo ${patch}
git -C uboot-imx/ apply ${patch}
