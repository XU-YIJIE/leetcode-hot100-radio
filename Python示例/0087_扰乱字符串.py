from collections import Counter
from functools import lru_cache


class Solution:
    def isScramble(self, s1, s2):
        @lru_cache(None)
        def dfs(i, j, n):
            a, b = s1[i:i + n], s2[j:j + n]
            if a == b:
                return True
            if Counter(a) != Counter(b):
                return False
            for k in range(1, n):
                # 切分后可以保持左右顺序，也可以交换
                if (dfs(i, j, k) and
                        dfs(i + k, j + k, n - k)):
                    return True
                if (dfs(i, j + n - k, k) and
                        dfs(i + k, j, n - k)):
                    return True
            return False

        return dfs(0, 0, len(s1))
