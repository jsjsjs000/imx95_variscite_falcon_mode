# -------------------- Set variables --------------------
toolchain_source=/opt/fsl-imx-xwayland/6.18-wrynose/environment-setup-armv8-2a-poky-linux

default="\e[0m"
red="\e[31m"
yellow="\e[33m"

echo "-------------------- U-Boot --------------------"
# Download U-boot
git clone --depth 1 https://github.com/varigit/uboot-imx.git -b lf_v2026.04_6.18.20-2.0.0_var01

if [ ! -d "uboot-imx/" ]; then
	echo -e "${red}Error: Folder 'uboot-imx/' not found.${default}"
	exit 1
fi

# Build U-Boot
cd uboot-imx/
source ${toolchain_source}

# Cleanup everything
make mrproper
make imx95_var_dart_defconfig

which pkg-config
pkg-config --cflags libssl libcrypto
env -u PKG_CONFIG_SYSROOT_DIR -u PKG_CONFIG_PATH /usr/bin/pkg-config --cflags libssl libcrypto
# make clean
env -u PKG_CONFIG_SYSROOT_DIR -u PKG_CONFIG_PATH -u PKG_CONFIG_LIBDIR PATH="/usr/bin:/bin:$PATH" \
    make -j$(nproc) HOSTCC=/usr/bin/gcc || {
	echo -e "${red}Error: Compile uboot-imx.${default}"
	exit 1
}

cd ..

echo "-------------------- ARM GNU toolchain --------------------"
# Download arm-gnu-toolchain
if [ ! -d "/opt/arm-gnu-toolchain-14.2.rel1-x86_64-arm-none-eabi" ]; then
	wget https://developer.arm.com/-/media/Files/downloads/gnu/14.2.rel1/binrel/arm-gnu-toolchain-14.2.rel1-x86_64-arm-none-eabi.tar.xz
	sudo tar -xf arm-gnu-toolchain-14.2.rel1-x86_64-arm-none-eabi.tar.xz -C /opt
fi

echo "-------------------- mkimage --------------------"
# Download imx_mkimage
git clone --depth 1 https://github.com/varigit/imx-mkimage -b lf-6.18.20_2.0.0_var01

if [ ! -d "imx-mkimage/" ]; then
	echo -e "${red}Error: Folder 'imx-mkimage/' not found.${default}"
	exit 1
fi

# cp -v imx-mkimage/iMX95/soc.mak imx-mkimage/scripts/*.sh imx-mkimage/iMX95/
# cp -v imx-mkimage/iMX8M/*.c imx-mkimage/iMX8M/*.sh  imx-mkimage/scripts/*.sh imx-mkimage/iMX95/
# cp -v imx-mkimage/iMX95/dtb_check.sh uboot-imx/scripts/

echo "-------------------- DDR firmware --------------------"
# Download DDR firmware
wget https://www.nxp.com/lgfiles/NMG/MAD/YOCTO/firmware-imx-8.32-1991416.bin

if [ ! -f "firmware-imx-8.32-1991416.bin" ]; then
	echo -e "${red}Error: File 'firmware-imx-8.32-1991416.bin' not found.${default}"
	exit 1
fi

chmod +x firmware-imx-8.32-1991416.bin
./firmware-imx-8.32-1991416.bin --auto-accept
rm firmware-imx-8.32-1991416.bin

if [ ! -d "firmware-imx-8.32-1991416/" ]; then
	echo -e "${red}Error: Folder 'firmware-imx-8.32-1991416/' not found.${default}"
	exit 1
fi

cp -v firmware-imx-8.32-1991416/firmware/ddr/synopsys/* imx-mkimage/iMX95/

echo "-------------------- ELE --------------------"
# Download ELE
wget https://www.nxp.com/lgfiles/NMG/MAD/YOCTO/firmware-ele-imx-2.0.4-93492e0.bin
chmod +x firmware-ele-imx-2.0.4-93492e0.bin
./firmware-ele-imx-2.0.4-93492e0.bin --auto-accept
rm firmware-ele-imx-2.0.4-93492e0.bin

if [ ! -d "firmware-ele-imx-2.0.4-93492e0/" ]; then
	echo -e "${red}Error: Folder 'firmware-ele-imx-2.0.4-93492e0/' not found.${default}"
	exit 1
fi

cp -v firmware-ele-imx-2.0.4-93492e0/mx95b0-ahab-container.img imx-mkimage/iMX95/

echo "-------------------- ATF --------------------"
# Download ATF
git clone --depth 1 https://github.com/varigit/imx-atf -b lf_v2.12_6.18.2-1.0.0_var01 

if [ ! -d "imx-atf/" ]; then
	echo -e "${red}Error: Folder 'imx-atf/' not found.${default}"
	exit 1
fi

# Build ATF
cd imx-atf/
source ${toolchain_source}
unset CFLAGS
unset LDFLAGS
unset AS
unset LD
make PLAT=imx95 bl31 || {
	echo -e "${red}Error: Compile imx-atf.${default}"
	exit 1
}
cp -v build/imx95/release/bl31.bin ../imx-mkimage/iMX95/
cd ..

echo "-------------------- OEI DDR --------------------"
# Download and build OEI DDR Image and OEI TCM Image
git clone --depth 1 https://github.com/varigit/imx-oei -b lf-6.18.20-2.0.0_var01

if [ ! -d "imx-oei/" ]; then
	echo -e "${red}Error: Folder 'imx-oei/' not found.${default}"
	exit 1
fi

cd imx-oei/
export OEI_CROSS_COMPILE=/opt/arm-gnu-toolchain-14.2.rel1-x86_64-arm-none-eabi/bin/arm-none-eabi-
make really-clean

# Depending on your SOM's RAM configuration, the DDR_CONFIG variable must be set accordingly:
# DART-MX95 2GB: lpddr5_2gb_6400mbps_train_timing
# DART-MX95 4GB: lpddr5_4gb_6400mbps_train_timing
# DART-MX95 8GB: lpddr5_8gb_6400mbps_train_timing
# DART-MX95 16GB: lpddr5_16gb_6400mbps_train_timing
# The default configuration is lpddr5_8gb_6400mbps_train_timing, as shown above.
# i.MX from devboard: NXP i.MX 95, 6x 1.8GHz, Cortex-A55 + Cortex-M7 + Cortex-M33
# 	8GB RAM, 32GB eMMC

make board=mx95-var-dart DEBUG=1 DDR_CONFIG=lpddr5_8gb_6400mbps_train_timing r=B0 oei=ddr
cp -v build/mx95-var-dart/ddr/oei-m33-ddr.bin ../imx-mkimage/iMX95/
make board=mx95-var-dart DEBUG=0 DDR_CONFIG=lpddr5_8gb_6400mbps_train_timing r=B0 oei=tcm
cp -v build/mx95-var-dart/tcm/oei-m33-tcm.bin ../imx-mkimage/iMX95/
cd ..

echo "-------------------- System Manager --------------------"
# Download and build System Manager
git clone --depth 1 https://github.com/varigit/imx-sm -b lf-6.18.20-2.0.0_var01

if [ ! -d "imx-sm/" ]; then
	echo -e "${red}Error: Folder 'imx-sm/' not found.${default}"
	exit 1
fi

cd imx-sm/
export SM_CROSS_COMPILE=/opt/arm-gnu-toolchain-14.2.rel1-x86_64-arm-none-eabi/bin/arm-none-eabi-
make really-clean
extra='M=0 INC_LIBC=1'  # disable MONITOR_MODE (interractive mode - execute commands from console)
# config='dart-mx95'
config='other/dart-mx95-m7deb'  # enable M7 with System Manager debug
make -j $(nproc --all) config=$config $extra cfg
make -j $(nproc --all) config=$config $extra img
# cp -v build/dart-mx95/m33_image.bin ../imx-mkimage/iMX95/
cp -v build/other/dart-mx95-m7deb/m33_image.bin ../imx-mkimage/iMX95/
cd ..

echo "-------------------- U-Boot binaries --------------------"
# Copy U-Boot binaries
# cp -v uboot-imx/tools/mkimage imx-mkimage/iMX95/mkimage_uboot
cp -v uboot-imx/u-boot.bin uboot-imx/spl/u-boot-spl.bin imx-mkimage/iMX95/
# cp -v uboot-imx/u-boot-nodtb.bin uboot-imx/spl/u-boot-spl.bin uboot-imx/arch/arm/dts/imx95-var-dart-sonataboard.dtb imx-mkimage/iMX95/

echo "-------------------- Boot image --------------------"
# Build boot image
cd imx-mkimage/
make clean
env -u CFLAGS -u CPPFLAGS -u LDFLAGS PATH="/usr/bin:/bin:$PATH" \
    make SOC=iMX95 flash_a55 REV=B0 OEI=YES LPDDR_TYPE=lpddr5 LPDDR_FUNC=train \
    CC=/usr/bin/gcc CFLAGS="-O2 -Wall -std=c99" || {
	echo -e "${red}Error: Compile mk-image.${default}"
	exit 1
}

mv iMX95/flash.bin iMX95/flash-normal.bin

echo "-------------------- Output files --------------------"
ls -al iMX95/flash-normal.bin
#> 2255872 B

if [ ! -f "iMX95/flash-normal.bin" ]; then
	echo -e "${red}Error: File 'iMX95/flash-normal.bin' not found.${default}"
	exit 1
fi

cd ../..
