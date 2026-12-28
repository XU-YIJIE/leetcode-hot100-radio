class Solution:
    def insert(self, intervals, newInterval):
        left, right = newInterval
        ans = []
        i, n = 0, len(intervals)
        while i < n and intervals[i][1] < left:
            ans.append(intervals[i])
            i += 1
        # 右端可能扩大，每次都用最新值判断
        while i < n and intervals[i][0] <= right:
            left = min(left, intervals[i][0])
            right = max(right, intervals[i][1])
            i += 1
        ans.append([left, right])
        while i < n:
            ans.append(intervals[i])
            i += 1
        return ans
