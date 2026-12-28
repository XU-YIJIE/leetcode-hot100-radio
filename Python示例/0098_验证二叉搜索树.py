# 力扣已提供 TreeNode 节点类型
from math import inf


class Solution:
    def isValidBST(self, root):
        def valid(node, lo, hi):
            if not node:
                return True
            # 每一层都保留祖先对取值范围的限制
            x = node.val
            if not lo < x < hi:
                return False
            return (valid(node.left, lo, x)
                    and valid(node.right, x, hi))

        return valid(root, -inf, inf)
