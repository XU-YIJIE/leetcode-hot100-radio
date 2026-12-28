from collections import deque


class Solution:
    def orangesRotting(self, grid):
        m, n = len(grid), len(grid[0])
        q = deque()
        fresh = 0
        for i in range(m):
            for j in range(n):
                if grid[i][j] == 2:
                    q.append((i, j))
                elif grid[i][j] == 1:
                    fresh += 1

        steps = [(1, 0), (-1, 0), (0, 1), (0, -1)]
        minutes = 0
        while q and fresh:
            # 本轮新腐烂的橘子，下一分钟才开始传播
            for _ in range(len(q)):
                r, c = q.popleft()
                for dr, dc in steps:
                    x, y = r + dr, c + dc
                    if not (0 <= x < m and 0 <= y < n):
                        continue
                    if grid[x][y] == 1:
                        grid[x][y] = 2
                        fresh -= 1
                        q.append((x, y))
            if q:
                minutes += 1
        return -1 if fresh else minutes
