class Solution:
    def uniquePaths(self, m, n):
        dp = [1] * n
        for i in range(1, m):
            for j in range(1, n):
                # 旧值来自上方，左边的值已更新到本行
                dp[j] += dp[j - 1]
        return dp[-1]
