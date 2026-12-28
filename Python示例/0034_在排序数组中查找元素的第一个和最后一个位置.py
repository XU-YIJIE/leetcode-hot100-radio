from bisect import bisect_left, bisect_right


class Solution:
    def searchRange(self, nums, target):
        left = bisect_left(nums, target)
        if left == len(nums) or nums[left] != target:
            return [-1, -1]
        # 第二次二分找到第一个严格大于目标的位置
        right = bisect_right(nums, target)
        return [left, right - 1]
