class Solution:
    def singleNumber(self, nums):
        ans = 0
        for x in nums:
            # 相同的数异或后会两两抵消
            ans ^= x
        return ans
