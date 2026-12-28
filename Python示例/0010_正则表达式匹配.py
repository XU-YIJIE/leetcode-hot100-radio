class Solution:
    def isMatch(self, s, p):
        m, n = len(s), len(p)
        dp = [[False] * (n + 1) for _ in range(m + 1)]
        dp[0][0] = True
        for i in range(m + 1):
            for j in range(1, n + 1):
                ch = p[j - 1]
                if ch == "*":
                    # 题目保证星号前有可重复的元素
                    dp[i][j] = dp[i][j - 2]
                    if i and p[j - 2] in (".", s[i - 1]):
                        dp[i][j] |= dp[i - 1][j]
                elif i and ch in (".", s[i - 1]):
                    dp[i][j] = dp[i - 1][j - 1]
        return dp[m][n]
