# Compile Variscite bootloader (Kernel 6.18.20) with falcon mode (fast boot without U-boot)
# Use Ubuntu 22.04

# 1. Install packages in Ubuntu
sudo apt install -y flex bison pkg-config libncurses-dev libyaml-dev libssl-dev colormake

# 2. Download scripts and patches
falcon_dir=~/imx95_variscite_falcon_mode

git clone https://github.com/jsjsjs000/imx95_variscite_falcon_mode.git ${falcon_dir}
chmod +x ${falcon_dir}/scripts/*.sh
# cd ${falcon_dir}

# 3. Download i.MX 95 plus bootloader packages
bootloader_dir=~/imx95-var-dart-bootloader/
# bootloader_dir=~/imx95-var-dart-bootloader-falcon/

mkdir ${bootloader_dir}
cd ${bootloader_dir}

${falcon_dir}/scripts/1-download_and_build_bootloader.sh

# list available SD cards
lsblk -e7
#> /dev/mmcblk0 or /dev/sda or /dev/sdb or ...
# '
  sd_card=/dev/mmcblk0  # PCO laptop
  sd_card=/dev/sda
  sd_card=/dev/sdb
  sd_card=/dev/sdc      # jarsulk home PC
'

# copy flash.bin to SD card
${falcon_dir}/scripts/2-write_bootloader_to_sd_card.sh ${sd_card}

# 4. Kernel standalone (a) of Kernel from Yocto (b)
# (Kernel standalone don't have modules)

# 4.a. Kernel standalone
# Download Linux Kernel. Or use Linux BSD in Yocto - Variscite 6.18.20
kernel_path=~/imx95-var-dart-linux/
${falcon_dir}/scripts/3-download_linux_kernel.sh ${kernel_path}
${falcon_dir}/scripts/4-apply_linux_kernel_patch.sh ${kernel_path}

# Apply falcon patches, compile bootloader and write to SD card
${falcon_dir}/scripts/6-apply_falcon_patches.sh
${falcon_dir}/scripts/5-compile_and_write_to_sd_card.sh kernel falcon ${sd_card} /media/$USER/root

${falcon_dir}/scripts/7-unmount_sd_card.sh
# remove SD card and run i.MX devboard

# -----------------------------------------------------------------------------
# Yocto version from Phytec - not tested:

# # 4.b. Kernel from Yocto - 4.b.1. in original build folder or 4.b.2. unpack Kernel
# # Set Yocto environment
# yocto_dir=~/phyLinux
# dir=`pwd`
# cd ${yocto_dir}
# source sources/poky/oe-init-build-env
# 
# # Build Kernel in Yocto
# bitbake phytec-qt6demo-image
# cd $dir  # return to original folder
# 
# # Apply falcon patches, compile bootloader and write to SD card
# cp patches/0001-falcon-mode-phytec-imx95-yocto.patch ${yocto_dir}/sources/meta-phytec/
# cd ${yocto_dir}/sources/meta-phytec/
# git apply 0001-falcon-mode-phytec-imx95-yocto.patch
# cd $dir  # return to original folder
# 
# # 4.b.1 Kernel in Yocto build folder - $$$$ not tested - test it in PCO
# cp patches/0001-falcon-mode-phytec-imx95-linux-imx.patch ${yocto_dir}/build/tmp/work/phyboard_pollux_imx95_3-phytec-linux/linux-imx/6.18.20-r0.0/git/
# cd ${yocto_dir}/build/tmp/work/phyboard_pollux_imx95_3-phytec-linux/linux-imx/6.18.20-r0.0/git/
# git apply 0001-falcon-mode-phytec-imx95-linux-imx.patch
# 
# cd ${yocto_dir}
# source sources/poky/oe-init-build-env
# bitbake -c compile -f linux-imx
# ls ${yocto_dir}/build/tmp/work/phyboard_pollux_imx95_3-phytec-linux/linux-imx/6.18.20-r0.0/build/arch/arm64/boot/dts/freescale/imx95-phyboard-pollux-rdk*
# cd $dir
# 
# # 4.b.2 unpack Kernel
# devtool modify -x linux-imx linux-imx
# cp patches/0001-falcon-mode-phytec-imx95-linux-imx.patch ${yocto_dir}/build/linux-imx/
# cd ${yocto_dir}/build/linux-imx/
# git apply 0001-falcon-mode-phytec-imx95-linux-imx.patch
# 
# cd ${yocto_dir}
# source sources/poky/oe-init-build-env
# bitbake -c compile -f linux-imx
# ls ${yocto_dir}/build/tmp/work/phyboard_pollux_imx95_3-phytec-linux/linux-imx/6.18.20-r0.0/linux-imx-6.18.20/arch/arm64/boot/dts/freescale/imx95-phyboard-pollux-rdk*
# cd $dir
# 
# # 4.b. continue
# # Compile normal U-boot with SPL command and write to SD card
# # Set variables: toolchain_source, toolchain_sysroot, yocto_dir, yocto_source, yocto_kernel_dir
# # in script '/scripts/5-compile_and_write_to_sd_card.sh'
# ${falcon_dir}/scripts/4-compile_and_write_to_sd_card.sh yocto normal ${sd_card}
# 
# ${falcon_dir}/scripts/6-unmount_sd_card.sh
# # remove SD card and run i.MX devboard
# 
# # Apply falcon patches, compile bootloader and write to SD card
# ${falcon_dir}/scripts/6-apply_falcon_patches.sh
# ${falcon_dir}/scripts/5-compile_and_write_to_sd_card.sh yocto falcon ${sd_card}
# 
# ${falcon_dir}/scripts/7-unmount_sd_card.sh
# # remove SD card and run i.MX devboard
# 
# # 5. Read system boot time
# # on i.MX Linux:
# systemd-analyze time
# #>   Normal:
# #> Startup finished in 1.939s (kernel) + 3.867s (userspace) = 5.806s 
# #> graphical.target reached after 3.860s in userspace
# #>   Falcon:
# #> Startup finished in 3.918s (kernel) + 5.766s (userspace) = 9.684s 
# #> graphical.target reached after 5.751s in userspace
# 
# # 6. Resize rootfs on SD card
# # on i.MX Linux - boot from SD card:
# parted /dev/mmcblk1 print  # SD card
# parted /dev/mmcblk1 resizepart 2 100%
# parted /dev/mmcblk1 print  # check again
# resize2fs /dev/mmcblk1p2
# reboot
# df -h

# 7. Copy SD card image from Yocto to SD card
# on PC from Yocto:
sudo rsync -ah --info=progress2 ~/var-fsl-yocto-imx95/build_xwayland/tmp/work/imx95_var_dart-poky-linux/pco-ml-image/1.0/deploy-pco-ml-image-image-complete/pco-ml-image-imx95-var-dart.rootfs.wic.zst /media/$USER/root/root/
# or on PC from ~/jarsulk-pco/sd cards images/:
sudo rsync -ah --info=progress2 ~/'jarsulk-pco/sd cards images/Variscite i.MX95/pco-ml-image/pco-ml-image-imx95-var-dart.rootfs-20261208143109.wic.zst' /media/$USER/root/root/

# 1.8GB
${falcon_dir}/scripts/7-unmount_sd_card.sh
# remove SD card and run i.MX devboard

# 8. Copy SD card image to eMMC
# # on i.MX Linux - boot from SD card:
lsblk

umount /dev/mmcblk0p1
zstdcat pco-ml-image-imx95-var-dart.rootfs-20261208143109.wic.zst | dd of=/dev/mmcblk0 bs=1M conv=fsync; sync

dd if=/boot/flash_falcon.bin of=/dev/mmcblk0 bs=1k seek=32 conv=fsync

cp /boot/u-boot-atf-container.img ${sd_card_root}/boot/
cp /boot/kernel-atf-dtb-container.img ${sd_card_root}/boot/

# 
# mkdir -p /mnt/sd_boot
# mount /dev/mmcblk0p1 /mnt/sd_boot/
# cp /boot/* /mnt/sd_boot/
# cp /home/root/.falcon/imx95-phyboard-pollux-rdk-falcon-emmc.dtb /mnt/sd_boot/imx95-phyboard-pollux-rdk-falcon.dtb
# umount /mnt/sd_boot/
# 
# # eMMC boot mode DIP switch on Phytec PhyBoard (1234): 0000
# poweroff
# # remove SD card from i.MX, power on i.MX


# boot from SD card and copy to eMMC
emmc_disk=/dev/mmcblk0
emmc=/run/media/root-mmcblk0p1
boot=${emmc}/boot

cd /boot/
cp bl31.bin ${boot}
cp u-boot.itb ${boot}
cp uImage ${boot}
cp imx95-var-dart-sonata-m7-falcon-emmc.dtb ${boot}
cp imx95-var-dart-sonata-m7-falcon-sdcard.dtb ${boot}
cp imx95-var-dart-sonata-m7-falcon-emmc.dtb ${boot}/imx95-var-dart-sonata-m7-falcon.dtb

# backup bootloader
dd if=${emmc_disk} of=imx-boot-sd_emmc_backup.bin bs=1K count=2048 skip=32 conv=fsync

# copy bootloader
dd if=imx-boot-sd.bin of=${emmc_disk} bs=1k seek=32 conv=fsync; sync

# # 9. Resize rootfs on eMMC
# # on i.MX Linux - boot from eMMC:
# parted /dev/mmcblk0 print  # eMMC
# parted /dev/mmcblk0 resizepart 2 100%
# parted /dev/mmcblk0 print  # check again
# resize2fs /dev/mmcblk0p2
# reboot
# df -h

# -----------------------------------------------------------------------------

# fix bug version `GLIBC_2.38' not found
# ./mkimage_imx8: /lib/x86_64-linux-gnu/libc.so.6: version `GLIBC_2.38' not found (required by ./mkimage_imx8)
sudo apt install build-essential zlib1g-dev
cd ~/imx95-var-dart-bootloader/imx-boot-tools/imx-mkimage/iMX95
rm -f mkimage_imx8

# Compare boot time
# SD card normal (devboard device tree):
# 25 s Weston desktop
# 23 s after init

# SD card falcon (devboard device tree):
# 10 s Weston desktop
# 13 s after init

# eMMC normal (SKO device tree):
# 16,5 s Weston desktop
# 19,4 s after init

# eMMC falcon (devboard device tree):
# 10 s Weston desktop
# 13 s after init





# code imx95-var-dart-linux/arch/arm64/boot/dts/freescale/Makefile
# dtb-$(CONFIG_ARCH_MXC) += imx95-var-dart-sonata-m7-falcon-emmc.dtb
# dtb-$(CONFIG_ARCH_MXC) += imx95-var-dart-sonata-m7-falcon-sdcard.dtb

# ${falcon_dir}/scripts/4-compile_and_write_to_sd_card.sh kernel normal ${sd_card}
${falcon_dir}/scripts/tmp2.sh




# -----------------------------------------------------------------------------
to do:
- kopiowanie 
u-boot-atf-container.img
kernel-atf-dtb-container.img
do / a nie do /boot/

- device tree jest chyba wbudowane w bootloader bo nie bierze z pliku - potrzebne do różnych dla SD card i eMMC
