class Solution:
    def search(self, nums, target):
        lo, hi = 0, len(nums) - 1
        while lo <= hi:
            mid = (lo + hi) // 2
            x = nums[mid]
            if x == target:
                return True
            if nums[lo] == x == nums[hi]:
                # 两端也是已排除的值，可以同时收缩
                lo += 1
                hi -= 1
            elif nums[lo] <= x:
                if nums[lo] <= target < x:
                    hi = mid - 1
                else:
                    lo = mid + 1
            else:
                if x < target <= nums[hi]:
                    lo = mid + 1
                else:
                    hi = mid - 1
        return False
