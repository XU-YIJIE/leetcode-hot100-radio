class Solution:
    def isValidSudoku(self, board):
        rows = [set() for _ in range(9)]
        cols = [set() for _ in range(9)]
        boxes = [set() for _ in range(9)]
        for i in range(9):
            for j in range(9):
                x = board[i][j]
                if x == ".":
                    continue
                # 把九个小宫按从左到右、从上到下编号
                b = i // 3 * 3 + j // 3
                for group in (rows[i], cols[j], boxes[b]):
                    if x in group:
                        return False
                    group.add(x)
        return True
