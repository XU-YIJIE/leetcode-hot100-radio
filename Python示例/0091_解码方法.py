class Solution:
    def numDecodings(self, s):
        prev, curr = 1, int(s[0] != "0")
        for i in range(1, len(s)):
            count = curr if s[i] != "0" else 0
            # 两位编码只接受十到二十六
            if 10 <= int(s[i - 1:i + 1]) <= 26:
                count += prev
            prev, curr = curr, count
        return curr
