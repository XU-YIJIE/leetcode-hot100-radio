class Solution:
    def searchMatrix(self, matrix, target):
        i, j = 0, len(matrix[0]) - 1
        # 从右上角出发，每步排除一列或一行
        while i < len(matrix) and j >= 0:
            x = matrix[i][j]
            if x == target:
                return True
            if x > target:
                j -= 1
            else:
                i += 1
        return False
