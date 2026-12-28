class Solution:
    def wordBreak(self, s, wordDict):
        n = len(s)
        ok = [True] + [False] * n
        for i in range(n):
            if not ok[i]:
                continue
            # 从可达的前缀出发，向后尝试每个单词
            for word in wordDict:
                if s.startswith(word, i):
                    ok[i + len(word)] = True
        return ok[n]
