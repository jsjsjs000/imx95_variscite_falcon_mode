# cd ~

# git clone \
#     --depth 1 \
#     --branch lf-6.18.2-1.0.0 \
#     https://github.com/nxp-imx-support/meta-imx-fastboot.git \
#     meta-imx-fastboot-v2



# cd ~/meta-imx-fastboot-v2

# echo "========== PATCHES =========="

# find recipes-bsp -type f \
#     \( -name '*.patch' -o -name '*.cfg' -o -name '*.bbappend' \) \
#     | sort

# echo
# echo "========== FALCON IMPLEMENTATION =========="

# grep -RInE \
#     'imx95|spl_fit_read|falcon|bl31_early_platform_setup2|flash_falcon' \
#     recipes-bsp recipes-kernel
  

#------------------

cd ~/meta-imx-fastboot-v2

FAST=~/meta-imx-fastboot-v2
BOOT=~/imx95-var-dart-bootloader

echo "========== U-BOOT =========="

# git -C "$BOOT/uboot-imx" apply --check \
#     "$FAST/recipes-bsp/u-boot/files/0001-fix-the-kernel-DTB-directly-in-SPL.patch"

# git -C "$BOOT/uboot-imx" apply \
#     "$FAST/recipes-bsp/u-boot/files/0001-imx9-scmi-soc-remove-the-ft_add_optee_node-call-from.patch"

git -C "$BOOT/uboot-imx" apply \
    ~/imx95_variscite_falcon_mode/patches/0001-falcon-mode-variscite-imx95-u-boot.patch


echo "========== ATF =========="

# git -C "$BOOT/imx-atf" apply \
#     "$FAST/recipes-bsp/imx-atf/files/0001-imx95-add-falcon-mode-support.patch"

git -C "$BOOT/imx-atf" apply \
    ~/imx95_variscite_falcon_mode/patches/0001-falcon-mode-variscite-imx95-atf.patch


echo "========== IMX-MKIMAGE =========="

# git -C "$BOOT/imx-mkimage" apply \
#     "$FAST/recipes-bsp/imx-mkimage/files/0001-imx95-add-falcon-mode-support.patch"

git -C "$BOOT/imx-mkimage" apply \
    ~/imx95_variscite_falcon_mode/patches/0001-falcon-mode-variscite-imx95-mkimage.patch

#------------------

# git -C "$BOOT/uboot-imx" apply \
#     --include=arch/arm/mach-imx/Makefile \
#     "$FAST/recipes-bsp/u-boot/files/0001-fix-the-kernel-DTB-directly-in-SPL.patch"

#------------------

exit 0

# =======================================

cd ~/imx95-var-dart-bootloader/uboot-imx
git diff HEAD > 0001-falcon-mode-variscite-imx95-u-boot.patch

# =======================================

