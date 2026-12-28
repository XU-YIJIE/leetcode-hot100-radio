from collections import deque


class Solution:
    def maxSlidingWindow(self, nums, k):
        q = deque()
        ans = []
        for i, x in enumerate(nums):
            if q and q[0] <= i - k:
                q.popleft()
            # 队尾较小的数更早过期，之后不会成为最大值
            while q and nums[q[-1]] <= x:
                q.pop()
            q.append(i)
            if i >= k - 1:
                ans.append(nums[q[0]])
        return ans
