class Solution:
    def climbStairs(self, n):
        # 零级和一级都只有一种走法
        a, b = 1, 1
        for _ in range(2, n + 1):
            a, b = b, a + b
        return b
