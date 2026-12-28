class Solution:
    def divide(self, dividend, divisor):
        low = -2147483648
        if dividend == low and divisor == -1:
            return 2147483647
        neg = (dividend < 0) != (divisor < 0)
        a = -dividend if dividend > 0 else dividend
        b = -divisor if divisor > 0 else divisor

        # 负数能容纳最小整数，翻倍前先检查下界
        pairs = []
        unit = -1
        while a <= b:
            pairs.append((b, unit))
            if b < -1073741824:
                break
            b += b
            unit += unit

        ans = 0
        for value, unit in reversed(pairs):
            if a <= value:
                a -= value
                ans += unit
        return ans if neg else -ans
