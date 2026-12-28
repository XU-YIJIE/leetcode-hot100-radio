class Solution:
    def search(self, nums, target):
        lo, hi = 0, len(nums) - 1
        while lo <= hi:
            mid = (lo + hi) // 2
            x = nums[mid]
            if x == target:
                return mid
            # 至少有一半有序，先检查目标是否在这一半
            if nums[lo] <= x:
                if nums[lo] <= target < x:
                    hi = mid - 1
                else:
                    lo = mid + 1
            else:
                if x < target <= nums[hi]:
                    lo = mid + 1
                else:
                    hi = mid - 1
        return -1
