class Solution:
    def countAndSay(self, n):
        s = "1"
        for _ in range(n - 1):
            parts = []
            i = 0
            while i < len(s):
                j = i + 1
                while j < len(s) and s[j] == s[i]:
                    j += 1
                # 先写连续个数，再写这个数字
                parts.append(str(j - i))
                parts.append(s[i])
                i = j
            s = "".join(parts)
        return s
