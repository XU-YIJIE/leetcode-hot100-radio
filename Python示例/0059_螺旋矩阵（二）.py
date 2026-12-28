class Solution:
    def generateMatrix(self, n):
        ans = [[0] * n for _ in range(n)]
        top = left = 0
        bottom = right = n - 1
        x = 1
        while top <= bottom:
            # 每填完一条边，就向内收缩对应的边界
            for j in range(left, right + 1):
                ans[top][j] = x
                x += 1
            top += 1
            for i in range(top, bottom + 1):
                ans[i][right] = x
                x += 1
            right -= 1
            for j in range(right, left - 1, -1):
                ans[bottom][j] = x
                x += 1
            bottom -= 1
            for i in range(bottom, top - 1, -1):
                ans[i][left] = x
                x += 1
            left += 1
        return ans
