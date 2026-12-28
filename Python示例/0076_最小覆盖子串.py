from collections import Counter


class Solution:
    def minWindow(self, s, t):
        if not t:
            return ""
        need = Counter(t)
        have = Counter()
        left = matched = start = 0
        best = len(s) + 1
        for right, ch in enumerate(s):
            have[ch] += 1
            if have[ch] == need[ch]:
                matched += 1

            # 每种字符都够了，尝试缩短窗口
            while matched == len(need):
                size = right - left + 1
                if size < best:
                    best, start = size, left
                old = s[left]
                if have[old] == need[old]:
                    matched -= 1
                have[old] -= 1
                left += 1
        return "" if best > len(s) else s[start:start + best]
