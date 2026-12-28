class Solution:
    def removeElement(self, nums, val):
        write = 0
        for x in nums:
            # 只把要保留的数写到前面
            if x != val:
                nums[write] = x
                write += 1
        return write
