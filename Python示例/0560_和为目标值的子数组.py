class Solution:
    def subarraySum(self, nums, k):
        # 空前缀也算一次，才能统计从下标零开始的段
        freq = {0: 1}
        prefix = ans = 0
        for x in nums:
            prefix += x
            ans += freq.get(prefix - k, 0)
            freq[prefix] = freq.get(prefix, 0) + 1
        return ans
