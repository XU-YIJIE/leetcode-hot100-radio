class Solution:
    def myAtoi(self, s):
        i, n = 0, len(s)
        while i < n and s[i] == " ":
            i += 1
        neg = i < n and s[i] == "-"
        if i < n and s[i] in "+-":
            i += 1

        limit = 2147483648 if neg else 2147483647
        num = 0
        while i < n and "0" <= s[i] <= "9":
            digit = int(s[i])
            # 追加之前就检查边界，不必解析超长整数
            if num > (limit - digit) // 10:
                return -limit if neg else limit
            num = num * 10 + digit
            i += 1
        return -num if neg else num
