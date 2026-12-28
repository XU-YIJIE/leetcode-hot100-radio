# 力扣已提供 TreeNode 节点类型
class Solution:
    def invertTree(self, root):
        if not root:
            return None
        # 先交换左右孩子，再翻转两棵子树
        root.left, root.right = root.right, root.left
        self.invertTree(root.left)
        self.invertTree(root.right)
        return root
