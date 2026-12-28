class Solution:
    def uniquePathsWithObstacles(self, obstacleGrid):
        dp = [0] * len(obstacleGrid[0])
        dp[0] = 1
        for row in obstacleGrid:
            for j, blocked in enumerate(row):
                if blocked:
                    # 清除上方留下的旧值，不能穿过障碍
                    dp[j] = 0
                elif j:
                    dp[j] += dp[j - 1]
        return dp[-1]
