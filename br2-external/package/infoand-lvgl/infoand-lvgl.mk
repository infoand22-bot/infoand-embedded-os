################################################################################
# InfoAND LVGL 9.2.2
################################################################################

INFOAND_LVGL_VERSION = 7f07a129e8d77f4984fff8e623fd5be18ff42e74
INFOAND_LVGL_SITE = https://github.com/lvgl/lvgl
INFOAND_LVGL_SITE_METHOD = git
INFOAND_LVGL_GIT_SUBMODULES = NO
INFOAND_LVGL_INSTALL_STAGING = YES
INFOAND_LVGL_CONF_OPTS = \
	-DLV_CONF_PATH=$(BR2_EXTERNAL_INFOAND_PATH)/package/infoand-lvgl/lv_conf.h \
	-DLV_CONF_INCLUDE_SIMPLE=ON \
	-DLV_CONF_BUILD_DISABLE_THORVG_INTERNAL=ON \
	-DLV_CONF_BUILD_DISABLE_EXAMPLES=ON \
	-DLV_CONF_BUILD_DISABLE_DEMOS=ON

$(eval $(cmake-package))
