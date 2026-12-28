# 力扣已提供 TreeNode 节点类型
class Solution:
    def diameterOfBinaryTree(self, root):
        best = 0

        def depth(node):
            nonlocal best
            if not node:
                return 0
            left = depth(node.left)
            right = depth(node.right)
            # 直径按边数计算，返回给父节点的只能选一边
            best = max(best, left + right)
            return 1 + max(left, right)

        depth(root)
        return best
