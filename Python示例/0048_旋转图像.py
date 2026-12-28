class Solution:
    def rotate(self, matrix):
        # 先沿主对角线翻转，再逐行左右翻转
        for i in range(len(matrix)):
            for j in range(i):
                a = matrix[i][j]
                matrix[i][j] = matrix[j][i]
                matrix[j][i] = a
        for row in matrix:
            row.reverse()
