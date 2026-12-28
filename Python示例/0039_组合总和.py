class Solution:
    def combinationSum(self, candidates, target):
        candidates.sort()
        ans, path = [], []

        def dfs(start, rest):
            if rest == 0:
                ans.append(path.copy())
                return
            for i in range(start, len(candidates)):
                x = candidates[i]
                if x > rest:
                    break
                path.append(x)
                # 允许重复用当前数，但不再往前找
                dfs(i, rest - x)
                path.pop()

        dfs(0, target)
        return ans
