class Solution:
    def removeDuplicates(self, nums):
        write = 0
        for x in nums:
            # 有序数组只需和最后保留的数比较
            if not write or nums[write - 1] != x:
                nums[write] = x
                write += 1
        return write
