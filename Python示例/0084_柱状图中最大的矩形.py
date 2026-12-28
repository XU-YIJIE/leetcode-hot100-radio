class Solution:
    def largestRectangleArea(self, heights):
        stack = []
        best = 0
        n = len(heights)
        for i in range(n + 1):
            # 最后补一根虚拟的零高度柱，结算剩下的柱子
            h = heights[i] if i < n else 0
            while stack and heights[stack[-1]] > h:
                height = heights[stack.pop()]
                left = stack[-1] + 1 if stack else 0
                best = max(best, height * (i - left))
            stack.append(i)
        return best
