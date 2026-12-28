class Solution:
    def totalNQueens(self, n):
        cols, diff, total = set(), set(), set()

        def dfs(r):
            if r == n:
                return 1
            count = 0
            for c in range(n):
                a, b = r - c, r + c
                if c in cols or a in diff or b in total:
                    continue
                cols.add(c)
                diff.add(a)
                total.add(b)
                # 只累加方案数，不必构造棋盘
                count += dfs(r + 1)
                cols.remove(c)
                diff.remove(a)
                total.remove(b)
            return count

        return dfs(0)
