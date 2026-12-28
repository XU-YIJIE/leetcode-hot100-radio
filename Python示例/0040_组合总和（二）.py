class Solution:
    def combinationSum2(self, candidates, target):
        candidates.sort()
        path, ans = [], []

        def dfs(start, rest):
            if rest == 0:
                ans.append(path.copy())
                return
            for i in range(start, len(candidates)):
                x = candidates[i]
                if x > rest:
                    break
                if i > start and candidates[i - 1] == x:
                    continue
                path.append(x)
                # 下次从后一位开始，每个位置只能用一次
                dfs(i + 1, rest - x)
                path.pop()

        dfs(0, target)
        return ans
