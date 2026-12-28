class Solution:
    def mySqrt(self, x):
        lo, hi = 0, x
        while lo < hi:
            # 取偏右中点，避免只剩两个数时停在原地
            mid = (lo + hi + 1) // 2
            if mid <= x // mid:
                lo = mid
            else:
                hi = mid - 1
        return lo
