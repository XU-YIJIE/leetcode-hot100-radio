class Solution:
    def maxArea(self, height):
        left, right = 0, len(height) - 1
        best = 0
        while left < right:
            h = min(height[left], height[right])
            best = max(best, h * (right - left))
            # 移动短边才可能增加水深
            if height[left] <= height[right]:
                left += 1
            else:
                right -= 1
        return best
