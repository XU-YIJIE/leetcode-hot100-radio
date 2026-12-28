class Solution:
    def addBinary(self, a, b):
        i, j = len(a) - 1, len(b) - 1
        ans = []
        carry = 0
        # 两串都读完后仍可能有进位
        while i >= 0 or j >= 0 or carry:
            if i >= 0:
                carry += int(a[i])
                i -= 1
            if j >= 0:
                carry += int(b[j])
                j -= 1
            carry, digit = divmod(carry, 2)
            ans.append(str(digit))
        return "".join(reversed(ans))
