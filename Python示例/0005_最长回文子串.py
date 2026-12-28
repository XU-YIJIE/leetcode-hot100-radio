class Solution:
    def longestPalindrome(self, s):
        start = best = 0
        n = len(s)
        for i in range(n):
            # 中心在字符上，或在两个字符之间
            for j in (i, i + 1):
                left, right = i, j
                while left >= 0 and right < n:
                    if s[left] != s[right]:
                        break
                    left -= 1
                    right += 1
                size = right - left - 1
                if size > best:
                    start, best = left + 1, size
        return s[start:start + best]
