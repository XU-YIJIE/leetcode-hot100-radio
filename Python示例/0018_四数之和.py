class Solution:
    def fourSum(self, nums, target):
        nums.sort()
        n = len(nums)
        ans = []
        for i in range(n - 3):
            if i and nums[i] == nums[i - 1]:
                continue
            for j in range(i + 1, n - 2):
                # 只在本层跳过重复选择
                if j > i + 1 and nums[j] == nums[j - 1]:
                    continue
                l, r = j + 1, n - 1
                while l < r:
                    a, b = nums[l], nums[r]
                    total = nums[i] + nums[j] + a + b
                    if total == target:
                        ans.append([nums[i], nums[j], a, b])
                    if total <= target:
                        while l < r and nums[l] == a:
                            l += 1
                    if total >= target:
                        while l < r and nums[r] == b:
                            r -= 1
        return ans
