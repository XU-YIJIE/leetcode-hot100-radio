from math import factorial


class Solution:
    def getPermutation(self, n, k):
        nums = list(range(1, n + 1))
        ans = []
        k -= 1
        while nums:
            # 每个首位对应同样多的排列
            size = factorial(len(nums) - 1)
            index, k = divmod(k, size)
            ans.append(str(nums.pop(index)))
        return "".join(ans)
