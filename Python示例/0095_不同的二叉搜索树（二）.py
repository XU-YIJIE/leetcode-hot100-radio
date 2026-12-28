# 力扣已提供 TreeNode 节点类型
class Solution:
    def generateTrees(self, n):
        def build(lo, hi):
            if lo > hi:
                # 空树也算一种选择，另一侧才能参与组合
                return [None]
            ans = []
            for x in range(lo, hi + 1):
                left = build(lo, x - 1)
                right = build(x + 1, hi)
                for a in left:
                    for b in right:
                        ans.append(TreeNode(x, a, b))
            return ans

        return build(1, n) if n else []
