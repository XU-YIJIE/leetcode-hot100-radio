class Solution:
    def coinChange(self, coins, amount):
        # 可行的方案最多用 amount 枚硬币
        inf = amount + 1
        dp = [0] + [inf] * amount
        for i in range(1, amount + 1):
            for coin in coins:
                if coin <= i:
                    dp[i] = min(dp[i], dp[i - coin] + 1)
        return -1 if dp[amount] == inf else dp[amount]
