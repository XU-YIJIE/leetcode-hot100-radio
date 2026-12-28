class Solution:
    def setZeroes(self, matrix):
        m, n = len(matrix), len(matrix[0])
        row_zero = 0 in matrix[0]
        col_zero = any(row[0] == 0 for row in matrix)
        # 借首行和首列存标记
        for i in range(1, m):
            for j in range(1, n):
                if matrix[i][j] == 0:
                    matrix[i][0] = matrix[0][j] = 0
        for i in range(1, m):
            for j in range(1, n):
                if matrix[i][0] == 0 or matrix[0][j] == 0:
                    matrix[i][j] = 0
        if row_zero:
            for j in range(n):
                matrix[0][j] = 0
        if col_zero:
            for row in matrix:
                row[0] = 0
