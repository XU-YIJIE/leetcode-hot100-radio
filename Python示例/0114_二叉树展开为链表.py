# 力扣已提供 TreeNode 节点类型
class Solution:
    def flatten(self, root):
        while root:
            if root.left:
                # 把原右子树接在左子树最右侧
                tail = root.left
                while tail.right:
                    tail = tail.right
                tail.right = root.right
                root.right = root.left
                root.left = None
            root = root.right
