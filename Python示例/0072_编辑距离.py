class Solution:
    def minDistance(self, word1, word2):
        n = len(word2)
        prev = list(range(n + 1))
        for i, a in enumerate(word1, 1):
            row = [i] + [0] * n
            for j, b in enumerate(word2, 1):
                if a == b:
                    row[j] = prev[j - 1]
                else:
                    # 依次对应删除、插入、替换
                    row[j] = 1 + min(prev[j], row[j - 1],
                                     prev[j - 1])
            prev = row
        return prev[n]
