from math import isqrt


class Solution:
    def numSquares(self, n):
        dp = [0] + [n] * n
        for i in range(1, n + 1):
            # 枚举最后加上的平方数
            for j in range(1, isqrt(i) + 1):
                dp[i] = min(dp[i], dp[i - j * j] + 1)
        return dp[n]
