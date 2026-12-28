from math import inf


class Solution:
    def findMedianSortedArrays(self, nums1, nums2):
        a, b = nums1, nums2
        if len(a) > len(b):
            a, b = b, a
        m, n = len(a), len(b)
        lo, hi = 0, m
        while lo <= hi:
            # 切口左侧共放一半，奇数时多放一个
            i = (lo + hi) // 2
            j = (m + n + 1) // 2 - i
            a_left = a[i - 1] if i else -inf
            b_left = b[j - 1] if j else -inf
            a_right = a[i] if i < m else inf
            b_right = b[j] if j < n else inf
            if a_left > b_right:
                hi = i - 1
            elif b_left > a_right:
                lo = i + 1
            else:
                left = max(a_left, b_left)
                if (m + n) % 2:
                    return left
                right = min(a_right, b_right)
                return (left + right) / 2
