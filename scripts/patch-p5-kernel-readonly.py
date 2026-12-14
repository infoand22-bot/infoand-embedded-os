#!/usr/bin/env python3
"""Disable all Melfas firmware programming and debug/factory write paths.

The Samsung P5 Melfas input driver remains intact for normal I2C touch reporting.
Only firmware flashing, debug-register writes and factory-test sysfs surfaces are
removed from the Linux 3.1.10 bring-up kernel.
"""
from pathlib import Path
import sys

if len(sys.argv) != 2:
    raise SystemExit("usage: patch-p5-kernel-readonly.py path/to/melfas_ts.c")

path = Path(sys.argv[1])
source = path.read_text()

def remove_once(start: str, end: str, label: str) -> None:
    global source
    a = source.find(start)
    if a < 0:
        raise SystemExit(f"missing {label} start marker")
    b = source.find(end, a + len(start))
    if b < 0:
        raise SystemExit(f"missing {label} end marker")
    source = source[:a] + source[b:]

def remove_including_once(start: str, end: str, label: str) -> None:
    global source
    a = source.find(start)
    if a < 0:
        raise SystemExit(f"missing {label} start marker")
    b = source.find(end, a + len(start))
    if b < 0:
        raise SystemExit(f"missing {label} end marker")
    source = source[:a] + source[b + len(end):]

def replace_once(old: str, new: str, label: str) -> None:
    global source
    if source.count(old) != 1:
        raise SystemExit(f"expected one {label} marker, found {source.count(old)}")
    source = source.replace(old, new, 1)

# Never enable any of the legacy write-capable paths through local defines.
for macro in (
    "#define DEBUG_MODE\n",
    "#define SET_DOWNLOAD_BY_GPIO\n",
    "#define TSP_FACTORY_TEST\n",
    "#define ENABLE_NOISE_TEST_MODE\n",
):
    if macro not in source:
        raise SystemExit(f"missing legacy feature define: {macro.strip()}")
    source = source.replace(macro, "", 1)

# Remove the complete debug-register command interface and its I2C write helpers.
remove_including_once(
    "#ifdef DEBUG_MODE\nstatic bool debug_on = false;",
    "#endif /* DEBUG_MODE */\n",
    "debug register command block",
)
replace_once(
    "#ifdef DEBUG_MODE\n\tif (debug_on) {\n\t\tlogging_function(ts);\n\t\treturn ;\n\t}\n#endif",
    "",
    "debug read-input hook",
)

# Remove all code that can program the Melfas controller.
remove_once(
    "static int check_slave_boot(",
    "static void inform_charger_connection(",
    "firmware/ISP/ISC update routines",
)
remove_once(
    "static ssize_t store_firmware(",
    "static ssize_t show_firmware_bin(",
    "firmware sysfs write handler",
)

# Remove debug sysfs write handlers.
remove_once(
    "static ssize_t store_debug_mode(",
    "static ssize_t show_threshold(",
    "debug sysfs write handlers",
)

# Remove both the factory-test device declaration and probe registration blocks.
while "#ifdef ENABLE_NOISE_TEST_MODE" in source:
    a = source.find("#ifdef ENABLE_NOISE_TEST_MODE")
    b = source.find("#endif", a)
    if b < 0:
        raise SystemExit("unterminated noise/factory sysfs block")
    source = source[:a] + source[b + len("#endif"):]

# Replace the entire sysfs/factory section with firmware-version reads only.
remove_once(
    "static DEVICE_ATTR(fw_dev",
    "static int melfas_ts_probe(",
    "debug and factory sysfs groups",
)
safe_sysfs = """static DEVICE_ATTR(fw_dev, S_IRUGO, show_firmware_dev, NULL);
static DEVICE_ATTR(fw_bin, S_IRUGO, show_firmware_bin, NULL);
static DEVICE_ATTR(fw_bin_slv, S_IRUGO, show_firmware_bin_slv, NULL);
static DEVICE_ATTR(fw_bin_detail, S_IRUGO, show_firmware_bin_detail, NULL);

static struct attribute *sec_touch_attributes[] = {
    &dev_attr_fw_dev.attr,
    &dev_attr_fw_bin.attr,
    &dev_attr_fw_bin_slv.attr,
    &dev_attr_fw_bin_detail.attr,
    NULL,
};

static struct attribute_group sec_touch_attr_group = {
    .attrs = sec_touch_attributes,
};

static int melfas_ts_probe("""
replace_once("static int melfas_ts_probe(", safe_sysfs, "read-only sysfs replacement")

# Remove the automatic firmware version comparison and update routine from probe.
probe = source.find("static int melfas_ts_probe(")
if probe < 0:
    raise SystemExit("missing Melfas probe")
a = source.find("#ifndef FW_FROM_FILE", probe)
b = source.find("\n\tinput = input_allocate_device();", a)
if a < 0 or b < 0:
    raise SystemExit("missing automatic firmware-update probe block")
source = source[:a] + "/* INFOAND: automatic firmware update/ISP/ISC disabled. */\n" + source[b:]

# Remove locals used only by the deleted firmware-update and factory-test paths.
unused = {
    "bool empty_chip = false;",
    "u8 val_mst = 0;",
    "u8 val_slv = 0;",
    "u8 fw_ver = 0;",
    "int ret_slv = 0;",
    "u8 val_core = 0;",
    "u8 val_private = 0;",
    "u8 val_public = 0;",
    "int ret_core = 0;",
    "int ret_private = 0;",
    "int ret_public = 0;",
    "int val_firm = -1;",
}
probe_start = source.find("static int melfas_ts_probe(")
probe_end = source.find("static int melfas_ts_remove(", probe_start)
if probe_start < 0 or probe_end < 0:
    raise SystemExit("cannot scope probe-only variable cleanup")
probe = source[probe_start:probe_end]
probe_lines = probe.splitlines()
probe_lines = [line for line in probe_lines if line.strip() not in unused]
source = source[:probe_start] + "\n".join(probe_lines) + "\n" + source[probe_end:]

# Keep download-related conditional blocks permanently disabled even if a build
# accidentally supplies one of the vendor feature macros.
readonly_registers = """/* Read-only Melfas firmware version registers; no downloader code or firmware blobs. */
#define MELFAS_FW_VER 0x43
#define ILJIN_FW_VER 0x60
#define MCSTS_FIRMWARE_VER_REG_MASTER 0x31
#define MCSTS_FIRMWARE_VER_REG_SLAVE 0x32
#define MCSTS_FIRMWARE_VER_REG_CORE 0x33
#define MCSTS_FIRMWARE_VER_REG_PRIVATE_CUSTOM 0x34
#define MCSTS_FIRMWARE_VER_REG_PUBLIC_CUSTOM 0x35
"""
replace_once('#ifdef SET_DOWNLOAD_BY_GPIO\n#include "mcs8000_download.h"\n#endif', readonly_registers, "read-only firmware register constants")
source = source.replace("#ifdef SET_DOWNLOAD_BY_GPIO", "#if 0 /* INFOAND read-only: firmware writes disabled */")

for forbidden in (
    "static int firmware_update(",
    "static ssize_t store_firmware(",
    "mcsdl_download_binary_file(",
    "mcsdl_download_binary_data(",
    "mms100_ISC_download_binary_data(",
    "static ssize_t store_debug_mode(",
    "static ssize_t store_debug_log(",
    "debug_i2c_write(",
    "key_handler(",
    "logging_function(",
    "sec_touch_factory_attr_group",
    "DEVICE_ATTR(fw_dev, S_IWUSR",
    "DEVICE_ATTR(debug_mode,",
    "DEVICE_ATTR(debug_log,",
):
    if forbidden in source:
        raise SystemExit(f"unsafe Melfas path remains: {forbidden}")

if "DEVICE_ATTR(fw_dev, S_IRUGO, show_firmware_dev, NULL);" not in source:
    raise SystemExit("Melfas firmware status sysfs is not read-only")
if "melfas_ts_read_input(ts);" not in source:
    raise SystemExit("normal Melfas touch reporting was removed")

path.write_text(source)
print("P5 Melfas input preserved; firmware update, ISP/ISC, debug writes and factory sysfs disabled.")
