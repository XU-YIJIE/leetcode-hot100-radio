class Solution:
    def longestCommonSubsequence(self, text1, text2):
        m, n = len(text1), len(text2)
        dp = [[0] * (n + 1) for _ in range(m + 1)]
        for i, a in enumerate(text1, 1):
            for j, b in enumerate(text2, 1):
                if a == b:
                    dp[i][j] = dp[i - 1][j - 1] + 1
                else:
                    # 末尾不同，尝试分别跳过其中一个
                    dp[i][j] = max(dp[i - 1][j], dp[i][j - 1])
        return dp[m][n]
