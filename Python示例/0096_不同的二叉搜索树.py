class Solution:
    def numTrees(self, n):
        dp = [1] + [0] * n
        for size in range(1, n + 1):
            for left in range(size):
                right = size - 1 - left
                # 左右子树可以独立选择
                dp[size] += dp[left] * dp[right]
        return dp[n]
