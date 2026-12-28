class Solution:
    def isInterleave(self, s1, s2, s3):
        m, n = len(s1), len(s2)
        if m + n != len(s3):
            return False
        dp = [[False] * (n + 1) for _ in range(m + 1)]
        dp[0][0] = True
        for i in range(m + 1):
            for j in range(n + 1):
                if i == j == 0:
                    continue
                # 最后一个字符可以来自任一来源串
                ch = s3[i + j - 1]
                if i and s1[i - 1] == ch:
                    dp[i][j] = dp[i - 1][j]
                if j and s2[j - 1] == ch:
                    dp[i][j] |= dp[i][j - 1]
        return dp[m][n]
