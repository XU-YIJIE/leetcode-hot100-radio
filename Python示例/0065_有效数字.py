class Solution:
    def isNumber(self, s):
        digit = dot = exp = False
        for i, ch in enumerate(s):
            if "0" <= ch <= "9":
                digit = True
            elif ch in "+-":
                if i and s[i - 1] not in "eE":
                    return False
            elif ch == ".":
                if dot or exp:
                    return False
                dot = True
            elif ch in "eE":
                if not digit or exp:
                    return False
                # 指数部分还必须重新读到至少一位数字
                digit = False
                exp = True
            else:
                return False
        return digit
