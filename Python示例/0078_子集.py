class Solution:
    def subsets(self, nums):
        ans, path = [], []

        def dfs(i):
            if i == len(nums):
                ans.append(path.copy())
                return
            # 先跳过，再选中，最后恢复
            dfs(i + 1)
            path.append(nums[i])
            dfs(i + 1)
            path.pop()

        dfs(0)
        return ans
