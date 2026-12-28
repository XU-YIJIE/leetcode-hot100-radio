class Solution:
    def jump(self, nums):
        jumps = end = far = 0
        # 不处理终点，避免多算一次跳跃
        for i in range(len(nums) - 1):
            far = max(far, i + nums[i])
            if i == end:
                jumps += 1
                end = far
        return jumps
