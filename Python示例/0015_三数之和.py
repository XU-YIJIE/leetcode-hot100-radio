class Solution:
    def threeSum(self, nums):
        nums.sort()
        ans = []
        for i in range(len(nums) - 2):
            if nums[i] > 0:
                break
            if i and nums[i] == nums[i - 1]:
                continue
            left, right = i + 1, len(nums) - 1
            while left < right:
                a, b = nums[left], nums[right]
                total = nums[i] + a + b
                if total == 0:
                    ans.append([nums[i], a, b])
                # 命中后两边都跳过相同的数
                if total <= 0:
                    while left < right and nums[left] == a:
                        left += 1
                if total >= 0:
                    while left < right and nums[right] == b:
                        right -= 1
        return ans
