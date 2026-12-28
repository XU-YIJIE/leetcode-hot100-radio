class Solution:
    def merge(self, intervals):
        intervals.sort(key=lambda pair: pair[0])
        ans = []
        for start, end in intervals:
            if ans and start <= ans[-1][1]:
                # 相交时只需要更新右端点
                ans[-1][1] = max(ans[-1][1], end)
            else:
                ans.append([start, end])
        return ans
