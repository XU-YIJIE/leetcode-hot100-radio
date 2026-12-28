class Solution:
    def permute(self, nums):
        n = len(nums)
        used = [False] * n
        ans, path = [], []

        def dfs():
            if len(path) == n:
                # 保存副本，后续回退不会改变这份答案
                ans.append(path.copy())
                return
            for i, x in enumerate(nums):
                if used[i]:
                    continue
                used[i] = True
                path.append(x)
                dfs()
                path.pop()
                used[i] = False

        dfs()
        return ans
