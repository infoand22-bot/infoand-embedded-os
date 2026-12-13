################################################################################
# InfoAND native shell
################################################################################

INFOAND_SHELL_VERSION = 0.1.0
INFOAND_SHELL_SITE = $(abspath $(BR2_EXTERNAL_INFOAND_PATH)/../../shell)
INFOAND_SHELL_SITE_METHOD = local
INFOAND_SHELL_DEPENDENCIES = infoand-lvgl
INFOAND_SHELL_CONF_OPTS = \
	-DINFOAND_DESKTOP=OFF \
	-DINFOAND_FBDEV=ON \
	-DINFOAND_USE_SYSTEM_LVGL=ON

$(eval $(cmake-package))
