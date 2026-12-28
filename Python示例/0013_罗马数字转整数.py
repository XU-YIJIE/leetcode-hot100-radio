class Solution:
    def romanToInt(self, s):
        value = {"I": 1, "V": 5, "X": 10, "L": 50,
                 "C": 100, "D": 500, "M": 1000}
        ans = 0
        for i, ch in enumerate(s):
            x = value[ch]
            # 较小符号在较大符号左边时要减去
            if i + 1 < len(s) and x < value[s[i + 1]]:
                ans -= x
            else:
                ans += x
        return ans
