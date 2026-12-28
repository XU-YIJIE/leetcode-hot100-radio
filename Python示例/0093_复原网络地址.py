class Solution:
    def restoreIpAddresses(self, s):
        ans, path = [], []

        def dfs(i):
            need = 4 - len(path)
            # 每段至少一位，最多三位
            if not need <= len(s) - i <= 3 * need:
                return
            if not need:
                ans.append(".".join(path))
                return
            for j in range(i, min(i + 3, len(s))):
                if j > i and s[i] == "0":
                    break
                part = s[i:j + 1]
                if int(part) > 255:
                    break
                path.append(part)
                dfs(j + 1)
                path.pop()

        dfs(0)
        return ans
