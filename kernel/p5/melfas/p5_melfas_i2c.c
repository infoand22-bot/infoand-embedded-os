// SPDX-License-Identifier: GPL-2.0-only
/*
 * InfoAND P5 Melfas legacy five-byte event protocol.
 *
 * This driver intentionally implements event reads only. It does not issue
 * controller configuration writes, firmware commands, resets or GPIO
 * bit-banging. It only asserts the documented active-high PJ2 power enable;
 * timing and suspend sequencing still require hardware validation.
 */
#include <linux/errno.h>
#include <linux/i2c.h>
#include <linux/input.h>
#include <linux/input/mt.h>
#include <linux/input/touchscreen.h>
#include <linux/interrupt.h>
#include <linux/gpio/consumer.h>
#include <linux/module.h>
#include <linux/of.h>

#include "p5_melfas_parser.h"

#define P5_MELFAS_DATA_REG	0x10
#define P5_MELFAS_REPORT_LEN	5
#define P5_MELFAS_SLOTS		10
#define P5_MELFAS_X_MAX		1279
#define P5_MELFAS_Y_MAX		799

struct p5_melfas {
	struct i2c_client *client;
	struct input_dev *input;
	struct touchscreen_properties prop;
};

static int p5_melfas_read_report(struct i2c_client *client,
				 p5_melfas_u8 report[P5_MELFAS_REPORT_LEN])
{
	u8 reg = P5_MELFAS_DATA_REG;
	struct i2c_msg msgs[] = {
		{
			.addr = client->addr,
			.flags = 0,
			.len = 1,
			.buf = &reg,
		},
		{
			.addr = client->addr,
			.flags = I2C_M_RD,
			.len = P5_MELFAS_REPORT_LEN,
			.buf = report,
		},
	};
	int ret;

	ret = i2c_transfer(client->adapter, msgs, ARRAY_SIZE(msgs));
	if (ret == ARRAY_SIZE(msgs))
		return 0;
	if (ret >= 0)
		return -EIO;

	return ret;
}

static void p5_melfas_release_all(struct input_dev *input)
{
	int slot;

	for (slot = 0; slot < P5_MELFAS_SLOTS; slot++) {
		input_mt_slot(input, slot);
		input_mt_report_slot_state(input, MT_TOOL_FINGER, false);
	}
	input_mt_sync_frame(input);
	input_sync(input);
}

static irqreturn_t p5_melfas_irq_thread(int irq, void *data)
{
	struct p5_melfas *ts = data;
	struct p5_melfas_event event;
	u8 report[P5_MELFAS_REPORT_LEN];
	int ret;

	ret = p5_melfas_read_report(ts->client, report);
	if (ret) {
		dev_err_ratelimited(&ts->client->dev,
				    "failed to read touch report: %d\n", ret);
		p5_melfas_release_all(ts->input);
		return IRQ_HANDLED;
	}

	ret = p5_melfas_parse_report(report, P5_MELFAS_Y_MAX,
				     P5_MELFAS_X_MAX, &event);
	if (ret == 1)
		return IRQ_HANDLED;
	if (ret) {
		dev_dbg_ratelimited(&ts->client->dev,
				    "ignored invalid touch report: %d\n", ret);
		return IRQ_HANDLED;
	}

	input_mt_slot(ts->input, event.slot);
	input_mt_report_slot_state(ts->input, MT_TOOL_FINGER, event.pressed);
	if (event.pressed) {
		touchscreen_report_pos(ts->input, &ts->prop,
				       event.x, event.y, true);
		input_report_abs(ts->input, ABS_MT_PRESSURE, event.pressure);
	}
	input_mt_sync_frame(ts->input);
	input_sync(ts->input);

	return IRQ_HANDLED;
}

static void p5_melfas_power_off(void *data)
{
	gpiod_set_value_cansleep(data, 0);
}

static int p5_melfas_probe(struct i2c_client *client)
{
	struct device *dev = &client->dev;
	struct p5_melfas *ts;
	struct input_dev *input;
	struct gpio_desc *enable;
	int ret;

	if (!i2c_check_functionality(client->adapter, I2C_FUNC_I2C))
		return dev_err_probe(dev, -EOPNOTSUPP,
				     "adapter does not support I2C transfers\n");

	if (client->irq <= 0)
		return dev_err_probe(dev, -EINVAL, "missing active-low IRQ\n");

	enable = devm_gpiod_get(dev, "enable", GPIOD_OUT_HIGH);
	if (IS_ERR(enable))
		return dev_err_probe(dev, PTR_ERR(enable),
				     "failed to enable touchscreen power GPIO\n");

	ret = devm_add_action_or_reset(dev, p5_melfas_power_off, enable);
	if (ret)
		return dev_err_probe(dev, ret,
				     "failed to register touchscreen power cleanup\n");

	ts = devm_kzalloc(dev, sizeof(*ts), GFP_KERNEL);
	if (!ts)
		return -ENOMEM;

	input = devm_input_allocate_device(dev);
	if (!input)
		return -ENOMEM;

	ts->client = client;
	ts->input = input;
	input->name = "InfoAND P5 Melfas Touchscreen";
	input->id.bustype = BUS_I2C;
	input->dev.parent = dev;
	input_set_capability(input, EV_KEY, BTN_TOUCH);

	input_set_abs_params(input, ABS_MT_POSITION_X, 0, P5_MELFAS_X_MAX, 0, 0);
	input_set_abs_params(input, ABS_MT_POSITION_Y, 0, P5_MELFAS_Y_MAX, 0, 0);
	input_set_abs_params(input, ABS_MT_PRESSURE, 0, 255, 0, 0);

	/* DTS dimensions are post-COOD_ROTATE_270; parser already inverts raw Y. */
	touchscreen_parse_properties(input, true, &ts->prop);

	ret = input_mt_init_slots(input, P5_MELFAS_SLOTS, INPUT_MT_DIRECT);
	if (ret)
		return dev_err_probe(dev, ret, "failed to initialize MT slots\n");

	ret = input_register_device(input);
	if (ret)
		return dev_err_probe(dev, ret, "failed to register input device\n");

	i2c_set_clientdata(client, ts);

	ret = devm_request_threaded_irq(dev, client->irq, NULL,
					p5_melfas_irq_thread,
					IRQF_ONESHOT | IRQF_TRIGGER_LOW,
					dev_name(dev), ts);
	if (ret)
		return dev_err_probe(dev, ret, "failed to request touch IRQ\n");

	dev_info(dev, "P5 five-byte Melfas event driver ready\n");
	return 0;
}

static const struct of_device_id p5_melfas_of_match[] = {
	{ .compatible = "samsung,p5-melfas" },
	{ }
};
MODULE_DEVICE_TABLE(of, p5_melfas_of_match);

static const struct i2c_device_id p5_melfas_id[] = {
	{ "p5-melfas", 0 },
	{ }
};
MODULE_DEVICE_TABLE(i2c, p5_melfas_id);

static struct i2c_driver p5_melfas_driver = {
	.driver = {
		.name = "p5-melfas",
		.of_match_table = p5_melfas_of_match,
	},
	.probe = p5_melfas_probe,
	.id_table = p5_melfas_id,
};
module_i2c_driver(p5_melfas_driver);

MODULE_AUTHOR("InfoAND");
MODULE_DESCRIPTION("Samsung P5 legacy Melfas touchscreen event driver");
MODULE_LICENSE("GPL");
