class Solution:
    def moveZeroes(self, nums):
        write = 0
        for x in nums:
            if x != 0:
                nums[write] = x
                write += 1
        # 原地写回，非零元素的相对顺序不变
        for i in range(write, len(nums)):
            nums[i] = 0
