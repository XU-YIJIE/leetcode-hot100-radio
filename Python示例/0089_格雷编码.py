class Solution:
    def grayCode(self, n):
        ans = [0]
        for bit in range(n):
            # 镜像追加，只把新的一位置为一
            for i in range(len(ans) - 1, -1, -1):
                ans.append(ans[i] | (1 << bit))
        return ans
