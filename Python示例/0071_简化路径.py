class Solution:
    def simplifyPath(self, path):
        stack = []
        for name in path.split("/"):
            if name in ("", "."):
                continue
            if name == "..":
                # 根目录没有上级
                if stack:
                    stack.pop()
            else:
                stack.append(name)
        return "/" + "/".join(stack)
