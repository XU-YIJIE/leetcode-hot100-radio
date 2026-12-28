class Solution:
    def lengthOfLastWord(self, s):
        i = len(s) - 1
        # 尾部的空格不计入长度
        while i >= 0 and s[i] == " ":
            i -= 1
        end = i
        while i >= 0 and s[i] != " ":
            i -= 1
        return end - i
