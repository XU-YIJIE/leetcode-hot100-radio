from collections import Counter


class Solution:
    def findAnagrams(self, s, p):
        need = Counter(p)
        window = Counter()
        ans = []
        for i, ch in enumerate(s):
            window[ch] += 1
            if i >= len(p):
                old = s[i - len(p)]
                window[old] -= 1
                if not window[old]:
                    del window[old]
            # 窗口的字母频次与目标相同
            if window == need:
                ans.append(i - len(p) + 1)
        return ans
