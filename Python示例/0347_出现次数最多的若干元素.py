from collections import Counter


class Solution:
    def topKFrequent(self, nums, k):
        buckets = [[] for _ in range(len(nums) + 1)]
        for x, count in Counter(nums).items():
            buckets[count].append(x)

        ans = []
        # 从高频桶向低频桶取数
        for bucket in reversed(buckets):
            for x in bucket:
                ans.append(x)
                if len(ans) == k:
                    return ans
