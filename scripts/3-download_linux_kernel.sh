#!/bin/bash

default="\e[0m"
red="\e[31m"
yellow="\e[33m"

function help_and_exit
{
	echo "usage:"
	echo "./scripts/3-download_linux_kernel.sh download_dir"
	echo "  download_dir - ~/imx95-var-dart-linux/"
	exit 1
}

download_dir=$1

# test download_dir variable
if [ -z "$download_dir" ]; then
	help_and_exit
	exit 1
fi

# test download_dir folder exists
if [ -d "$download_dir" ]; then
	echo -e "${red}Folder ${download_dir} exists.${default}"
	exit 1
fi

git clone --depth 1 https://github.com/varigit/linux-imx.git -b lf-6.18.y_6.18.20-2.0.0_var01 ${download_dir}
