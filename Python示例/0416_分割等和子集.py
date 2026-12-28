class Solution:
    def canPartition(self, nums):
        total = sum(nums)
        if total % 2:
            return False
        goal = total // 2
        ok = [True] + [False] * goal
        for x in nums:
            # 从大到小更新，保证同一个元素只用一次
            for i in range(goal, x - 1, -1):
                ok[i] = ok[i] or ok[i - x]
        return ok[goal]
