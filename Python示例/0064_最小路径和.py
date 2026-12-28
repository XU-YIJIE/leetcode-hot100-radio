class Solution:
    def minPathSum(self, grid):
        m, n = len(grid), len(grid[0])
        dp = grid[0].copy()
        for j in range(1, n):
            dp[j] += dp[j - 1]
        for i in range(1, m):
            # 第一列只能从上方到达
            dp[0] += grid[i][0]
            for j in range(1, n):
                dp[j] = min(dp[j], dp[j - 1]) + grid[i][j]
        return dp[-1]
