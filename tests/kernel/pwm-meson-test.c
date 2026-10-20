// SPDX-License-Identifier: GPL-2.0 OR BSD-3-Clause
/* Private KUnit fixture: actual CCF + PWM core, synthetic clock and RAM MMIO. */
#include <kunit/test.h>
#include <linux/device.h>
#include <linux/notifier.h>

struct mp_test {
	struct device *dev;
	struct pwm_chip *chip;
	struct pwm_device *pwm[2];
	struct pwm_lookup lookup[2];
	struct clk_hw hw;
	struct clk *clk;
	struct notifier_block nb;
	struct meson_pwm_data data;
	u32 regs[3];
	unsigned long rate;
	unsigned int pre, post, abort, sets;
	bool veto, callback_error, registered, notified, added, table;
};

static unsigned long mp_recalc(struct clk_hw *hw, unsigned long parent)
{
	return container_of(hw, struct mp_test, hw)->rate;
}

static int mp_determine(struct clk_hw *hw, struct clk_rate_request *req)
{
	req->rate = clamp_val(req->rate, 6000000UL, 48000000UL);
	req->rate = (req->rate / 6000000UL) * 6000000UL;
	return 0;
}

static int mp_set(struct clk_hw *hw, unsigned long rate, unsigned long parent)
{
	struct mp_test *ctx = container_of(hw, struct mp_test, hw);

	ctx->sets++;
	if (ctx->callback_error)
		return -EIO;
	ctx->rate = rate;
	return 0;
}

static const struct clk_ops mp_clk_ops = {
	.recalc_rate = mp_recalc,
	.determine_rate = mp_determine,
	.set_rate = mp_set,
};

static int mp_notify(struct notifier_block *nb, unsigned long event, void *data)
{
	struct mp_test *ctx = container_of(nb, struct mp_test, nb);

	if (event == PRE_RATE_CHANGE) {
		ctx->pre++;
		return ctx->veto ? NOTIFY_BAD : NOTIFY_OK;
	}
	if (event == POST_RATE_CHANGE)
		ctx->post++;
	if (event == ABORT_RATE_CHANGE)
		ctx->abort++;
	return NOTIFY_OK;
}

static void mp_cleanup(void *arg)
{
	struct mp_test *ctx = arg;
	unsigned int i;

	for (i = 0; i < 2; i++)
		if (!IS_ERR_OR_NULL(ctx->pwm[i]))
			pwm_put(ctx->pwm[i]);
	if (ctx->table)
		pwm_remove_table(ctx->lookup, 2);
	if (ctx->added)
		pwmchip_remove(ctx->chip);
	if (!IS_ERR_OR_NULL(ctx->chip))
		pwmchip_put(ctx->chip);
	if (ctx->notified)
		clk_notifier_unregister(ctx->clk, &ctx->nb);
	if (!IS_ERR_OR_NULL(ctx->clk))
		clk_put(ctx->clk);
	if (ctx->registered)
		clk_hw_unregister(&ctx->hw);
	if (!IS_ERR_OR_NULL(ctx->dev))
		root_device_unregister(ctx->dev);
}

static int mp_init(struct kunit *test)
{
	struct clk_init_data init = { .name = "mp-clock", .ops = &mp_clk_ops };
	struct mp_test *ctx;
	struct meson_pwm *meson;
	unsigned int i;
	int ret;

	ctx = kunit_kzalloc(test, sizeof(*ctx), GFP_KERNEL);
	KUNIT_ASSERT_NOT_NULL(test, ctx);
	test->priv = ctx;
	KUNIT_ASSERT_EQ(test, kunit_add_action_or_reset(test, mp_cleanup, ctx), 0);
	ctx->dev = root_device_register("mp-pwm");
	KUNIT_ASSERT_FALSE(test, IS_ERR(ctx->dev));
	ctx->rate = 6000000;
	ctx->hw.init = &init;
	ret = clk_hw_register(ctx->dev, &ctx->hw);
	KUNIT_ASSERT_EQ(test, ret, 0);
	ctx->registered = true;
	ctx->clk = clk_hw_get_clk(&ctx->hw, NULL);
	KUNIT_ASSERT_FALSE(test, IS_ERR(ctx->clk));
	ctx->nb.notifier_call = mp_notify;
	ret = clk_notifier_register(ctx->clk, &ctx->nb);
	KUNIT_ASSERT_EQ(test, ret, 0);
	ctx->notified = true;
	ctx->chip = pwmchip_alloc(ctx->dev, 2, sizeof(*meson));
	KUNIT_ASSERT_FALSE(test, IS_ERR(ctx->chip));
	ctx->chip->ops = &meson_pwm_ops;
	meson = to_meson_pwm(ctx->chip);
	meson->data = &ctx->data;
	meson->base = (void __iomem *)ctx->regs;
	spin_lock_init(&meson->lock);
	/* Distinct neighbor sentinels, nonzero counts, unrelated misc bits. */
	ctx->regs[0] = 0x00310017;
	ctx->regs[1] = 0x00410029;
	ctx->regs[2] = BIT(20) | BIT(15);
	for (i = 0; i < 2; i++)
		meson->channels[i].clk = ctx->clk;
	ret = pwmchip_add(ctx->chip);
	KUNIT_ASSERT_EQ(test, ret, 0);
	ctx->added = true;
	for (i = 0; i < 2; i++) {
		ctx->lookup[i].provider = "mp-pwm";
		ctx->lookup[i].index = i;
		ctx->lookup[i].con_id = i ? "mp-b" : "mp-a";
		ctx->lookup[i].period = 4000000;
	}
	pwm_add_table(ctx->lookup, 2);
	ctx->table = true;
	for (i = 0; i < 2; i++) {
		ctx->pwm[i] = pwm_get(NULL, ctx->lookup[i].con_id);
		KUNIT_ASSERT_FALSE(test, IS_ERR(ctx->pwm[i]));
	}
	return 0;
}

static bool mp_same(const struct pwm_state *a, const struct pwm_state *b)
{
	return a->period == b->period && a->duty_cycle == b->duty_cycle &&
		a->polarity == b->polarity && a->enabled == b->enabled &&
		a->usage_power == b->usage_power;
}

static void mp_reset_counts(struct mp_test *ctx)
{
	ctx->pre = ctx->post = ctx->abort = ctx->sets = 0;
	meson_pwm_test_writes = 0;
}

static void mp_veto(struct kunit *test, unsigned int id, bool legacy)
{
	struct mp_test *ctx = test->priv;
	struct pwm_state before = {
		.period = 4000000, .duty_cycle = 1000000,
		.polarity = PWM_POLARITY_NORMAL, .enabled = legacy,
		.usage_power = true,
	};
	struct pwm_state want, got, peer;
	u32 saved[3];
	unsigned long rate;
	int ret;

	KUNIT_ASSERT_EQ(test, pwm_apply_might_sleep(ctx->pwm[id], &before), 0);
	pwm_get_state(ctx->pwm[id], &got);
	KUNIT_ASSERT_TRUE(test, mp_same(&got, &before));
	pwm_get_state(ctx->pwm[!id], &peer);
	memcpy(saved, ctx->regs, sizeof(saved));
	rate = clk_get_rate(ctx->clk);
	want = before;
	want.enabled = !legacy;
	if (legacy)
		want.polarity = PWM_POLARITY_INVERSED;
	ctx->veto = true;
	mp_reset_counts(ctx);
	ret = pwm_apply_might_sleep(ctx->pwm[id], &want);
	KUNIT_EXPECT_EQ_MSG(test, ret, -EBUSY, "PWM-ERR");
	KUNIT_EXPECT_EQ_MSG(test, meson_pwm_test_writes, 0U, "PWM-WRITES");
	KUNIT_EXPECT_TRUE_MSG(test, !memcmp(saved, ctx->regs, sizeof(saved)), "PWM-REGS");
	pwm_get_state(ctx->pwm[id], &got);
	KUNIT_EXPECT_TRUE_MSG(test, mp_same(&got, &before), "PWM-CACHE");
	KUNIT_EXPECT_EQ(test, ctx->pre, 1U);
	KUNIT_EXPECT_EQ(test, ctx->abort, 1U);
	KUNIT_EXPECT_EQ(test, ctx->post, 0U);
	KUNIT_EXPECT_EQ(test, ctx->sets, 0U);
	KUNIT_EXPECT_EQ(test, clk_get_rate(ctx->clk), rate);
	pwm_get_state(ctx->pwm[!id], &got);
	KUNIT_EXPECT_TRUE(test, mp_same(&got, &peer));
	/* Do not turn baseline's swallowed-error cache into a fake retry control. */
	if (ret != -EBUSY)
		return;
	ctx->veto = false;
	mp_reset_counts(ctx);
	KUNIT_ASSERT_EQ(test, pwm_apply_might_sleep(ctx->pwm[id], &want), 0);
	KUNIT_EXPECT_EQ(test, meson_pwm_test_writes, 2U);
	KUNIT_EXPECT_EQ(test, ctx->pre, 1U);
	KUNIT_EXPECT_EQ(test, ctx->post, 1U);
	KUNIT_EXPECT_EQ(test, ctx->abort, 0U);
	KUNIT_EXPECT_EQ(test, ctx->sets, 1U);
	KUNIT_EXPECT_EQ(test, clk_get_rate(ctx->clk), legacy ? 48000000UL : 12000000UL);
	KUNIT_EXPECT_EQ(test, ctx->regs[id], legacy ? 0xffff0000U : 0x2ee08ca0U);
	KUNIT_EXPECT_EQ(test, ctx->regs[!id], saved[!id]);
	KUNIT_EXPECT_EQ(test, ctx->regs[2], saved[2] | BIT(id));
	pwm_get_state(ctx->pwm[id], &got);
	KUNIT_EXPECT_TRUE(test, mp_same(&got, &want));
}

static void enable_veto_a(struct kunit *t) { mp_veto(t, 0, false); }
static void enable_veto_b(struct kunit *t) { mp_veto(t, 1, false); }
static void legacy_disable_veto_a(struct kunit *t) { mp_veto(t, 0, true); }
static void legacy_disable_veto_b(struct kunit *t) { mp_veto(t, 1, true); }

static void mp_success(struct kunit *test, unsigned int id, bool modern)
{
	struct mp_test *ctx = test->priv;
	struct pwm_state want = {
		.period = 4000000, .duty_cycle = 1000000,
		.polarity = PWM_POLARITY_NORMAL, .enabled = true,
	};
	struct pwm_state got;
	struct meson_pwm_channel_data *d = &meson_pwm_per_channel_data[id];
	u32 peer = ctx->regs[!id], misc = ctx->regs[2];

	ctx->data.has_constant = modern;
	ctx->data.has_polarity = modern;
	mp_reset_counts(ctx);
	KUNIT_ASSERT_EQ(test, pwm_apply_might_sleep(ctx->pwm[id], &want), 0);
	KUNIT_EXPECT_EQ(test, ctx->pre, 1U);
	KUNIT_EXPECT_EQ(test, ctx->post, 1U);
	KUNIT_EXPECT_EQ(test, ctx->sets, 1U);
	KUNIT_EXPECT_EQ(test, ctx->abort, 0U);
	KUNIT_EXPECT_EQ(test, meson_pwm_test_writes, 2U);
	KUNIT_EXPECT_EQ(test, clk_get_rate(ctx->clk), 12000000UL);
	KUNIT_EXPECT_EQ(test, ctx->regs[id], 0x2ee08ca0U);
	KUNIT_EXPECT_EQ(test, ctx->regs[2], misc | BIT(id));
	pwm_get_state(ctx->pwm[id], &got);
	KUNIT_EXPECT_TRUE(test, mp_same(&got, &want));
	want.polarity = PWM_POLARITY_INVERSED;
	mp_reset_counts(ctx);
	KUNIT_ASSERT_EQ(test, pwm_apply_might_sleep(ctx->pwm[id], &want), 0);
	KUNIT_EXPECT_EQ(test, meson_pwm_test_writes, 2U);
	KUNIT_EXPECT_EQ(test, ctx->regs[id], modern ? 0x2ee08ca0U : 0x8ca02ee0U);
	KUNIT_EXPECT_EQ(test, ctx->regs[2], misc | BIT(id) | (modern ? d->inv_en_mask : 0));
	/* Ordinary disable uses no CCF setter, even with veto armed. */
	want.polarity = PWM_POLARITY_NORMAL;
	want.enabled = false;
	ctx->veto = true;
	mp_reset_counts(ctx);
	KUNIT_ASSERT_EQ(test, pwm_apply_might_sleep(ctx->pwm[id], &want), 0);
	KUNIT_EXPECT_EQ(test, meson_pwm_test_writes, 1U);
	KUNIT_EXPECT_EQ(test, ctx->pre, 0U);
	KUNIT_EXPECT_EQ(test, ctx->sets, 0U);
	KUNIT_EXPECT_EQ(test, ctx->regs[2], misc);
	want.polarity = PWM_POLARITY_INVERSED;
	ctx->veto = false;
	mp_reset_counts(ctx);
	KUNIT_ASSERT_EQ(test, pwm_apply_might_sleep(ctx->pwm[id], &want), 0);
	KUNIT_EXPECT_EQ(test, meson_pwm_test_writes, modern ? 1U : 2U);
	KUNIT_EXPECT_EQ(test, ctx->pre, modern ? 0U : 1U);
	KUNIT_EXPECT_EQ(test, ctx->post, modern ? 0U : 1U);
	KUNIT_EXPECT_EQ(test, ctx->sets, modern ? 0U : 1U);
	KUNIT_EXPECT_EQ(test, clk_get_rate(ctx->clk), modern ? 12000000UL : 48000000UL);
	KUNIT_EXPECT_EQ(test, ctx->regs[id], modern ? 0x2ee08ca0U : 0xffff0000U);
	KUNIT_EXPECT_EQ(test, ctx->regs[2], misc | (modern ? d->inv_en_mask : BIT(id)));
	KUNIT_EXPECT_EQ(test, ctx->regs[!id], peer);
	pwm_get_state(ctx->pwm[id], &got);
	KUNIT_EXPECT_TRUE(test, mp_same(&got, &want));
}

static void legacy_success_a(struct kunit *t) { mp_success(t, 0, false); }
static void legacy_success_b(struct kunit *t) { mp_success(t, 1, false); }
static void modern_success_a(struct kunit *t) { mp_success(t, 0, true); }
static void modern_success_b(struct kunit *t) { mp_success(t, 1, true); }

static void ccf_veto_control(struct kunit *test)
{
	struct mp_test *ctx = test->priv;

	ctx->veto = true;
	mp_reset_counts(ctx);
	KUNIT_EXPECT_EQ(test, clk_set_rate(ctx->clk, 12000000), -EBUSY);
	KUNIT_EXPECT_EQ(test, ctx->pre, 1U);
	KUNIT_EXPECT_EQ(test, ctx->abort, 1U);
	KUNIT_EXPECT_EQ(test, ctx->post, 0U);
	KUNIT_EXPECT_EQ(test, ctx->sets, 0U);
	KUNIT_EXPECT_EQ(test, clk_get_rate(ctx->clk), 6000000UL);
	KUNIT_EXPECT_EQ(test, meson_pwm_test_writes, 0U);
}

static void ccf_callback_error_is_not_veto(struct kunit *test)
{
	struct mp_test *ctx = test->priv;

	ctx->callback_error = true;
	mp_reset_counts(ctx);
	/* Characterize pinned CCF; NOT a desired generic error policy. */
	KUNIT_EXPECT_EQ(test, clk_set_rate(ctx->clk, 12000000), 0);
	KUNIT_EXPECT_EQ(test, ctx->pre, 1U);
	KUNIT_EXPECT_EQ(test, ctx->sets, 1U);
	KUNIT_EXPECT_EQ(test, ctx->abort, 0U);
	KUNIT_EXPECT_EQ(test, clk_get_rate(ctx->clk), 6000000UL);
	KUNIT_EXPECT_EQ(test, meson_pwm_test_writes, 0U);
}

static struct kunit_case mp_cases[] = {
	KUNIT_CASE(enable_veto_a), KUNIT_CASE(enable_veto_b),
	KUNIT_CASE(legacy_disable_veto_a), KUNIT_CASE(legacy_disable_veto_b),
	KUNIT_CASE(legacy_success_a), KUNIT_CASE(legacy_success_b),
	KUNIT_CASE(modern_success_a), KUNIT_CASE(modern_success_b),
	KUNIT_CASE(ccf_veto_control), KUNIT_CASE(ccf_callback_error_is_not_veto),
	{}
};
static struct kunit_suite mp_suite = {
	.name = "meson_pwm_clock_error", .init = mp_init, .test_cases = mp_cases,
};
kunit_test_suite(mp_suite);
