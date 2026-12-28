class Solution:
    def removeDuplicates(self, nums):
        write = 0
        for x in nums:
            # 与倒数第二个已保留的数比较
            if write < 2 or nums[write - 2] != x:
                nums[write] = x
                write += 1
        return write
