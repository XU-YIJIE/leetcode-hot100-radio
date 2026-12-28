# 力扣已提供 TreeNode 节点类型
class Solution:
    def isSymmetric(self, root):
        def mirror(a, b):
            if not a or not b:
                return a is b
            # 外侧与外侧、内侧与内侧分别比较
            return (a.val == b.val
                    and mirror(a.left, b.right)
                    and mirror(a.right, b.left))

        return not root or mirror(root.left, root.right)
