class Solution:
    def rob(self, nums):
        prev = best = 0
        for x in nums:
            # 跳过当前房间，或选它并跳过前一间
            prev, best = best, max(best, prev + x)
        return best
