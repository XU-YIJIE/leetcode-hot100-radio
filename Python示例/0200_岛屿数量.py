from collections import deque


class Solution:
    def numIslands(self, grid):
        m, n = len(grid), len(grid[0])
        steps = [(1, 0), (-1, 0), (0, 1), (0, -1)]
        count = 0
        for i in range(m):
            for j in range(n):
                if grid[i][j] != "1":
                    continue
                count += 1
                q = deque([(i, j)])
                grid[i][j] = "0"
                while q:
                    r, c = q.popleft()
                    for dr, dc in steps:
                        x, y = r + dr, c + dc
                        if not (0 <= x < m and 0 <= y < n):
                            continue
                        if grid[x][y] == "1":
                            # 入队时标记，避免重复入队
                            grid[x][y] = "0"
                            q.append((x, y))
        return count
