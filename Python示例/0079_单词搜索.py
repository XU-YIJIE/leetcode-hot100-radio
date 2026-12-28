class Solution:
    def exist(self, board, word):
        m, n = len(board), len(board[0])

        def dfs(i, j, k):
            if not (0 <= i < m and 0 <= j < n):
                return False
            ch = board[i][j]
            if ch != word[k]:
                return False
            if k == len(word) - 1:
                return True
            board[i][j] = None
            found = (dfs(i - 1, j, k + 1)
                     or dfs(i + 1, j, k + 1)
                     or dfs(i, j - 1, k + 1)
                     or dfs(i, j + 1, k + 1))
            # 返回前还原，其他路径可以再次使用这里
            board[i][j] = ch
            return found

        for i in range(m):
            for j in range(n):
                if dfs(i, j, 0):
                    return True
        return False
