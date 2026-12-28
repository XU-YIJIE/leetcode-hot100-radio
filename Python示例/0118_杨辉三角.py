class Solution:
    def generate(self, numRows):
        ans = []
        for i in range(numRows):
            row = [1] * (i + 1)
            # 两端保留 1，内部用上一行相邻两数之和
            for j in range(1, i):
                row[j] = ans[-1][j - 1] + ans[-1][j]
            ans.append(row)
        return ans
