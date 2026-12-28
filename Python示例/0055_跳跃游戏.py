class Solution:
    def canJump(self, nums):
        far = 0
        for i, jump in enumerate(nums):
            # 无法到达的位置不能用来更新最远距离
            if i > far:
                return False
            far = max(far, i + jump)
            if far >= len(nums) - 1:
                return True
        return False
