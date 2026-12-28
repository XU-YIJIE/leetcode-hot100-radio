class Solution:
    def firstMissingPositive(self, nums):
        n = len(nums)
        for i in range(n):
            while 1 <= nums[i] <= n:
                j = nums[i] - 1
                # 目标位置已有这个值，避免重复交换
                if nums[j] == nums[i]:
                    break
                nums[i], nums[j] = nums[j], nums[i]
        for i, x in enumerate(nums):
            if x != i + 1:
                return i + 1
        return n + 1
