class Solution:
    def strStr(self, haystack, needle):
        p = needle
        if not p:
            return 0
        prefix = [0] * len(p)
        j = 0
        for i in range(1, len(p)):
            while j and p[i] != p[j]:
                j = prefix[j - 1]
            if p[i] == p[j]:
                j += 1
            prefix[i] = j

        j = 0
        for i, ch in enumerate(haystack):
            # 失配时回退模式串，文本位置不回退
            while j and ch != p[j]:
                j = prefix[j - 1]
            if ch == p[j]:
                j += 1
            if j == len(p):
                return i - j + 1
        return -1
