class Solution:
    def maxProduct(self, nums):
        low = high = best = nums[0]
        for i in range(1, len(nums)):
            x = nums[i]
            # 负数会让大小关系反转，先保留两种旧乘积
            a, b = low * x, high * x
            low = min(x, a, b)
            high = max(x, a, b)
            best = max(best, high)
        return best
