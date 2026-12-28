class Solution:
    def searchInsert(self, nums, target):
        lo, hi = 0, len(nums)
        # 在左闭右开区间里找第一个不小于目标的位置
        while lo < hi:
            mid = (lo + hi) // 2
            if nums[mid] < target:
                lo = mid + 1
            else:
                hi = mid
        return lo
