// SPDX-License-Identifier: GPL-2.0-only
/*
 * InfoAND P5 CMC623 transport.
 *
 * Probe performs no bus transaction and does not manipulate power/reset.
 * Reads intentionally use two separate i2c_transfer() calls to preserve
 * the historical P5 transaction sequence.
 */
#include <linux/errno.h>
#include <linux/i2c.h>
#include <linux/module.h>
#include <linux/mutex.h>
#include <linux/of.h>
#include <linux/slab.h>

#include "p5_cmc623_i2c.h"
#include "p5_cmc623_protocol.h"

struct p5_cmc623 {
    struct i2c_client *client;
    struct mutex lock;
};

static struct p5_cmc623 *p5_cmc623_from_dev(struct device *dev)
{
    if (!dev)
        return NULL;

    return dev_get_drvdata(dev);
}

int p5_cmc623_write16(struct device *dev, u8 reg, u16 value)
{
    struct p5_cmc623 *cmc = p5_cmc623_from_dev(dev);
    u8 data[P5_CMC623_WRITE_LEN];
    struct i2c_msg msg;
    int ret;

    if (!cmc)
        return -ENODEV;

    ret = p5_cmc623_encode_write(reg, value, data);
    if (ret)
        return ret;

    msg.addr = cmc->client->addr;
    msg.flags = 0;
    msg.len = sizeof(data);
    msg.buf = data;

    mutex_lock(&cmc->lock);
    ret = i2c_transfer(cmc->client->adapter, &msg, 1);
    mutex_unlock(&cmc->lock);

    if (ret == 1)
        return 0;
    if (ret >= 0)
        return -EIO;

    return ret;
}
EXPORT_SYMBOL_GPL(p5_cmc623_write16);

int p5_cmc623_read16(struct device *dev, u8 reg, u16 *value)
{
    struct p5_cmc623 *cmc = p5_cmc623_from_dev(dev);
    u8 reg_addr = reg;
    u8 data[P5_CMC623_READ_LEN];
    struct i2c_msg msg;
    int ret;

    if (!cmc)
        return -ENODEV;
    if (!value)
        return -EINVAL;

    msg.addr = cmc->client->addr;
    msg.flags = 0;
    msg.len = sizeof(reg_addr);
    msg.buf = &reg_addr;

    mutex_lock(&cmc->lock);
    ret = i2c_transfer(cmc->client->adapter, &msg, 1);
    if (ret == 1) {
        msg.flags = I2C_M_RD;
        msg.len = sizeof(data);
        msg.buf = data;
        ret = i2c_transfer(cmc->client->adapter, &msg, 1);
        if (ret == 1)
            ret = p5_cmc623_decode_read(data, value);
        else if (ret >= 0)
            ret = -EIO;
    } else if (ret >= 0) {
        ret = -EIO;
    }
    mutex_unlock(&cmc->lock);

    return ret;
}
EXPORT_SYMBOL_GPL(p5_cmc623_read16);

static int p5_cmc623_probe(struct i2c_client *client)
{
    struct device *dev = &client->dev;
    struct p5_cmc623 *cmc;

    if (!i2c_check_functionality(client->adapter, I2C_FUNC_I2C))
        return dev_err_probe(dev, -EOPNOTSUPP,
                             "adapter does not support raw I2C transfers\n");

    cmc = devm_kzalloc(dev, sizeof(*cmc), GFP_KERNEL);
    if (!cmc)
        return -ENOMEM;

    cmc->client = client;
    mutex_init(&cmc->lock);
    i2c_set_clientdata(client, cmc);

    /* Deliberately no register access, GPIO, regulator, or reset at probe. */
    dev_info(dev, "P5 CMC623 transport bound; hardware left untouched\n");
    return 0;
}

static const struct of_device_id p5_cmc623_of_match[] = {
    { .compatible = "samsung,p5-cmc623" },
    { }
};
MODULE_DEVICE_TABLE(of, p5_cmc623_of_match);

static const struct i2c_device_id p5_cmc623_id[] = {
    { "p5-cmc623", 0 },
    { }
};
MODULE_DEVICE_TABLE(i2c, p5_cmc623_id);

static struct i2c_driver p5_cmc623_driver = {
    .driver = {
        .name = "p5-cmc623",
        .of_match_table = p5_cmc623_of_match,
    },
    .probe = p5_cmc623_probe,
    .id_table = p5_cmc623_id,
};
module_i2c_driver(p5_cmc623_driver);

MODULE_AUTHOR("InfoAND");
MODULE_DESCRIPTION("Samsung P5 CMC623 I2C transport");
MODULE_LICENSE("GPL");
