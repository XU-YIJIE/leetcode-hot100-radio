# 力扣已提供 TreeNode 节点类型
class Solution:
    def maxDepth(self, root):
        if not root:
            return 0
        # 当前层加上更深的子树
        left = self.maxDepth(root.left)
        right = self.maxDepth(root.right)
        return 1 + max(left, right)
