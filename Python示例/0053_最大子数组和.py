class Solution:
    def maxSubArray(self, nums):
        end = best = nums[0]
        for i in range(1, len(nums)):
            # 之前的和为负时，从当前元素重新开始
            end = nums[i] + max(0, end)
            best = max(best, end)
        return best
