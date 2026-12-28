class Solution:
    def longestCommonPrefix(self, strs):
        if not strs:
            return ""
        first = strs[0]
        for i, ch in enumerate(first):
            # 把字符串左对齐，逐列核对
            for word in strs:
                if i == len(word) or word[i] != ch:
                    return first[:i]
        return first
