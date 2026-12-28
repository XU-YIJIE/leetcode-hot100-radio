class Solution:
    def solveNQueens(self, n):
        cols, diff, total = set(), set(), set()
        ans, path = [], []

        def dfs(r):
            if r == n:
                ans.append(["." * c + "Q" + "." * (n - c - 1)
                            for c in path])
                return
            for c in range(n):
                # 同一斜线上的行列差或行列和相同
                a, b = r - c, r + c
                if c in cols or a in diff or b in total:
                    continue
                cols.add(c)
                diff.add(a)
                total.add(b)
                path.append(c)
                dfs(r + 1)
                path.pop()
                cols.remove(c)
                diff.remove(a)
                total.remove(b)

        dfs(0)
        return ans
