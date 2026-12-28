class Solution:
    def combine(self, n, k):
        ans, path = [], []

        def dfs(start):
            need = k - len(path)
            if not need:
                ans.append(path.copy())
                return
            # 当前数之后至少要留下 need - 1 个数
            for x in range(start, n - need + 2):
                path.append(x)
                dfs(x + 1)
                path.pop()

        dfs(1)
        return ans
