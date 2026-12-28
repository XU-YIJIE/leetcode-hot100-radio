class Solution:
    def permuteUnique(self, nums):
        nums.sort()
        used = [False] * len(nums)
        ans, path = [], []

        def dfs():
            if len(path) == len(nums):
                ans.append(path.copy())
                return
            for i, x in enumerate(nums):
                if used[i]:
                    continue
                # 相同的数按下标先后顺序进入路径
                if i and x == nums[i - 1] and not used[i - 1]:
                    continue
                used[i] = True
                path.append(x)
                dfs()
                path.pop()
                used[i] = False

        dfs()
        return ans
