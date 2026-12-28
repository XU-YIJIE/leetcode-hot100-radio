class Solution:
    def twoSum(self, nums, target):
        seen = {}
        for i, x in enumerate(nums):
            # 先找搭档，再存自己，避免重复使用同一位置
            need = target - x
            if need in seen:
                return [seen[need], i]
            seen[x] = i
        return []
