class Solution:
    def decodeString(self, s):
        stack = []
        part, count = [], 0
        for ch in s:
            if ch.isdigit():
                count = count * 10 + int(ch)
            elif ch == "[":
                # 把外层前缀和重复次数一起保存
                stack.append((part, count))
                part, count = [], 0
            elif ch == "]":
                prefix, times = stack.pop()
                prefix.append("".join(part) * times)
                part = prefix
            else:
                part.append(ch)
        return "".join(part)
