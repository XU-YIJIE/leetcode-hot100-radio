class Solution:
    def letterCombinations(self, digits):
        if not digits:
            return []
        keys = ["", "", "abc", "def", "ghi", "jkl",
                "mno", "pqrs", "tuv", "wxyz"]
        path, ans = [], []

        def dfs(i):
            if i == len(digits):
                ans.append("".join(path))
                return
            # 第 i 层只选第 i 个按键上的字母
            for ch in keys[int(digits[i])]:
                path.append(ch)
                dfs(i + 1)
                path.pop()

        dfs(0)
        return ans
