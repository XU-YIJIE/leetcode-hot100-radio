class Solution:
    def isPalindrome(self, x):
        if x < 0 or (x != 0 and x % 10 == 0):
            return False
        half = 0
        while x > half:
            half = half * 10 + x % 10
            x //= 10
        # 奇数位时，去掉反转部分最后的中间位
        return x == half or x == half // 10
