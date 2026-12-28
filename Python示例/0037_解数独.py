class Solution:
    def solveSudoku(self, board):
        digits = "123456789"
        rows = [set(digits) for _ in range(9)]
        cols = [set(digits) for _ in range(9)]
        boxes = [set(digits) for _ in range(9)]
        empty = []
        for i in range(9):
            for j in range(9):
                b = i // 3 * 3 + j // 3
                x = board[i][j]
                if x == ".":
                    empty.append((i, j, b))
                else:
                    rows[i].remove(x)
                    cols[j].remove(x)
                    boxes[b].remove(x)

        def choices(cell):
            i, j, b = cell
            return rows[i] & cols[j] & boxes[b]

        def dfs():
            if not empty:
                return True
            # 优先填候选最少的格子
            cell = min(empty, key=lambda c: len(choices(c)))
            empty.remove(cell)
            i, j, b = cell
            for x in choices(cell):
                board[i][j] = x
                rows[i].remove(x)
                cols[j].remove(x)
                boxes[b].remove(x)
                if dfs():
                    return True
                rows[i].add(x)
                cols[j].add(x)
                boxes[b].add(x)
                board[i][j] = "."
            empty.append(cell)
            return False

        dfs()
