class Solution:
    def reverse(self, x):
        # 用负数运算，避免对最小负数取绝对值
        negative = x < 0
        if x > 0:
            x = -x
        last = 8 if negative else 7
        ans = 0
        while x:
            x, digit = divmod(x, 10)
            # Python 负数整除向下取整，调整为向零截断
            if digit:
                x += 1
                digit = 10 - digit
            if ans < -214748364:
                return 0
            if ans == -214748364 and digit > last:
                return 0
            ans = ans * 10 - digit
        return ans if negative else -ans
