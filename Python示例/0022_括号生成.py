class Solution:
    def generateParenthesis(self, n):
        ans, path = [], []

        def dfs(left, right):
            if right == n:
                ans.append("".join(path))
                return
            if left < n:
                path.append("(")
                dfs(left + 1, right)
                path.pop()
            # 只有未配对的左括号才能匹配右括号
            if right < left:
                path.append(")")
                dfs(left, right + 1)
                path.pop()

        dfs(0, 0)
        return ans
