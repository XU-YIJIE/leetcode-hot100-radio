class Solution:
    def isValid(self, s):
        pairs = {")": "(", "]": "[", "}": "{"}
        stack = []
        for ch in s:
            if ch not in pairs:
                stack.append(ch)
            # 右括号只能和最近的未闭合左括号配对
            elif not stack or stack.pop() != pairs[ch]:
                return False
        return not stack
