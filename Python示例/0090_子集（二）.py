class Solution:
    def subsetsWithDup(self, nums):
        nums.sort()
        ans, path = [], []

        def dfs(start):
            ans.append(path.copy())
            for i in range(start, len(nums)):
                # 本层只尝试一次相同的值
                if i > start and nums[i] == nums[i - 1]:
                    continue
                path.append(nums[i])
                dfs(i + 1)
                path.pop()

        dfs(0)
        return ans
