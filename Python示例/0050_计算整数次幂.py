class Solution:
    def myPow(self, x, n):
        if n < 0:
            x, n = 1 / x, -n
        ans = 1.0
        while n:
            # 当前二进制位是一，才需要乘这一项
            if n & 1:
                ans *= x
            x *= x
            n >>= 1
        return ans
