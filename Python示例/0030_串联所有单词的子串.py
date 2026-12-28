from collections import Counter


class Solution:
    def findSubstring(self, s, words):
        n, size = len(words), len(words[0])
        if n * size > len(s):
            return []
        need = Counter(words)
        ans = []
        # 每种起始偏移分别滑动，一次移动一个词
        for start in range(size):
            left = start
            seen = Counter()
            for i in range(start, len(s) - size + 1, size):
                word = s[i:i + size]
                if word not in need:
                    seen.clear()
                    left = i + size
                    continue
                seen[word] += 1
                while seen[word] > need[word]:
                    seen[s[left:left + size]] -= 1
                    left += size
                if i + size - left == n * size:
                    ans.append(left)
        return ans
