class Solution:
    def multiply(self, num1, num2):
        m, n = len(num1), len(num2)
        digits = [0] * (m + n)
        for i in range(m - 1, -1, -1):
            a = int(num1[i])
            for j in range(n - 1, -1, -1):
                k = i + j + 1
                total = digits[k] + a * int(num2[j])
                # 本位留个位数，进位送到左边
                carry, digits[k] = divmod(total, 10)
                digits[k - 1] += carry
        s = "".join(map(str, digits))
        return s.lstrip("0") or "0"
