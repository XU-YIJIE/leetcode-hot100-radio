class Solution:
    def longestValidParentheses(self, s):
        stack = [-1]
        best = 0
        for i, ch in enumerate(s):
            if ch == "(":
                stack.append(i)
            else:
                stack.pop()
                if not stack:
                    # 无法匹配的右括号成为新的左边界
                    stack.append(i)
                else:
                    best = max(best, i - stack[-1])
        return best
