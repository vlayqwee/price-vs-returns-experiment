# ==============================================================================
# Price Lines vs. Return Bars: Experimental Analysis Pipeline
# ==============================================================================
# NOTE: When pointed at bot_data/chart_study.csv, this script analyzes synthetic
# bot-generated responses to validate data cleaning, balance checks, models,
# and figures prior to HSRC approval. For live Spring 2027 human data, switch
# the filter below to participant._is_bot == 0 and the live session code.
# ==============================================================================

dir.create("results", showWarnings = FALSE)

# 1. Load and clean oTree export ------------------------------------------------
raw <- read.csv("bot_data/chart_study.csv", stringsAsFactors = FALSE, check.names = FALSE)

# Keep completed synthetic bot runs (for live human data, use == 0)
df <- raw[
  raw[["participant._is_bot"]] == 1 &
    !is.na(raw[["player.expected_return"]]) &
    !is.na(raw[["player.perceived_risk"]]) &
    raw[["player.trade_choice"]] != "",
]

data <- data.frame(
  participant_code = df[["participant.code"]],
  treatment = factor(
    df[["player.treatment"]],
    levels = c("price_line", "return_bars"),
    labels = c("Price Line", "Return Bars")
  ),
  is_return_bars = ifelse(df[["player.treatment"]] == "return_bars", 1, 0),
  expected_return = as.numeric(df[["player.expected_return"]]),
  perceived_risk = as.numeric(df[["player.perceived_risk"]]),
  trade_choice = factor(df[["player.trade_choice"]], levels = c("buy", "hold", "sell")),
  active_trade = ifelse(df[["player.trade_choice"]] %in% c("buy", "sell"), 1, 0),
  stringsAsFactors = FALSE
)

cat("\n=== 1. SAMPLE & RANDOMIZATION BALANCE CHECK ===\n")
counts <- table(data$treatment)
print(counts)
print(binom.test(counts["Return Bars"], sum(counts), p = 0.5))

# 2. Descriptive summary by treatment group ------------------------------------
cat("\n=== 2. SUMMARY STATISTICS BY CHART FORMAT ===\n")
summary_table <- do.call(rbind, lapply(levels(data$treatment), function(g) {
  sub <- data[data$treatment == g, ]
  data.frame(
    treatment            = g,
    n                    = nrow(sub),
    mean_expected_return = round(mean(sub$expected_return), 2),
    sd_expected_return   = round(sd(sub$expected_return), 2),
    median_expected_ret  = round(median(sub$expected_return), 2),
    mean_perceived_risk  = round(mean(sub$perceived_risk), 2),
    sd_perceived_risk    = round(sd(sub$perceived_risk), 2),
    median_risk          = round(median(sub$perceived_risk), 2),
    share_buy            = round(mean(sub$trade_choice == "buy"), 3),
    share_hold           = round(mean(sub$trade_choice == "hold"), 3),
    share_sell           = round(mean(sub$trade_choice == "sell"), 3),
    share_active_trade   = round(mean(sub$active_trade), 3),
    stringsAsFactors     = FALSE
  )
}))
print(summary_table, row.names = FALSE)
write.csv(summary_table, "results/summary_by_treatment.csv", row.names = FALSE)

# 3. Hypothesis tests & treatment-effect regressions ---------------------------
cat("\n=== 3A. OUTCOME 1: EXPECTED NEXT-MONTH RETURN (%) ===\n")
print(t.test(expected_return ~ treatment, data = data))
print(wilcox.test(expected_return ~ treatment, data = data))
print(summary(lm(expected_return ~ is_return_bars, data = data)))

cat("\n=== 3B. OUTCOME 2: PERCEIVED RISK (1-7 SCALE) ===\n")
print(t.test(perceived_risk ~ treatment, data = data))
print(wilcox.test(perceived_risk ~ treatment, data = data))
print(summary(lm(perceived_risk ~ is_return_bars, data = data)))

cat("\n=== 3C. OUTCOME 3: TRADING DECISION (BUY / HOLD / SELL) ===\n")
choice_tab <- table(data$treatment, data$trade_choice)
print(choice_tab)
print(fisher.test(choice_tab))

cat("\n--- Active Trading (Buy or Sell vs. Hold) ---\n")
print(summary(lm(active_trade ~ is_return_bars, data = data)))
print(summary(glm(active_trade ~ is_return_bars, data = data, family = binomial())))

# 4. Export publication-ready charts -------------------------------------------
png("results/fig1_expected_return_and_risk.png", width = 1100, height = 500, res = 140)
par(mfrow = c(1, 2), mar = c(4.5, 4.5, 3, 1.5))

boxplot(
  expected_return ~ treatment,
  data = data,
  col = c("#93c5fd", "#6ee7b7"),
  border = "#1e293b",
  ylab = "Expected M13 Return (%)",
  xlab = "Chart Format",
  main = "Expected Next-Month Return"
)
abline(h = 0, lty = 2, col = "#64748b")
means_ret <- tapply(data$expected_return, data$treatment, mean)
points(1:2, means_ret, pch = 18, cex = 1.6, col = "#0f172a")

boxplot(
  perceived_risk ~ treatment,
  data = data,
  col = c("#93c5fd", "#6ee7b7"),
  border = "#1e293b",
  ylim = c(1, 7),
  ylab = "Perceived Risk (1 = Low, 7 = High)",
  xlab = "Chart Format",
  main = "Perceived Risk"
)
means_risk <- tapply(data$perceived_risk, data$treatment, mean)
points(1:2, means_risk, pch = 18, cex = 1.6, col = "#0f172a")
dev.off()

png("results/fig2_trading_choices.png", width = 850, height = 520, res = 140)
par(mar = c(4.5, 4.5, 3, 1.5))
props <- prop.table(choice_tab, margin = 1) * 100
bp <- barplot(
  props,
  beside = TRUE,
  col = c("#2563eb", "#16a34a"),
  border = NA,
  ylim = c(0, max(props) + 12),
  ylab = "Share of Participants (%)",
  xlab = "Trading Decision ($1.00 Transaction Fee)",
  main = "Trading Choices by Chart Format",
  legend.text = rownames(props),
  args.legend = list(x = "topright", bty = "n")
)
text(bp, props + 2.5, labels = sprintf("%.1f%%", props), cex = 0.85, col = "#0f172a")
dev.off()

cat("\nSaved results/summary_by_treatment.csv and 2 figures in results/.\n")
