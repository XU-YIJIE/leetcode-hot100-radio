class Solution:
    def partitionLabels(self, s):
        last = {ch: i for i, ch in enumerate(s)}
        start = end = 0
        ans = []
        for i, ch in enumerate(s):
            end = max(end, last[ch])
            # 前面出现过的字母到这里都已结束
            if i == end:
                ans.append(end - start + 1)
                start = i + 1
        return ans
