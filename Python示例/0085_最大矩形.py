class Solution:
    def maximalRectangle(self, matrix):
        if not matrix:
            return 0
        n = len(matrix[0])
        heights = [0] * (n + 1)
        best = 0
        for row in matrix:
            # 固定底边，得到一张连续高度的柱状图
            for i, x in enumerate(row):
                heights[i] = heights[i] + 1 if x == "1" else 0
            stack = []
            for i, h in enumerate(heights):
                while stack and heights[stack[-1]] > h:
                    height = heights[stack.pop()]
                    left = stack[-1] + 1 if stack else 0
                    best = max(best, height * (i - left))
                stack.append(i)
        return best
