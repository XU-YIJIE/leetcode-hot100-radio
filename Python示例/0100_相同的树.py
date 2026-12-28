# 力扣已提供 TreeNode 节点类型
class Solution:
    def isSameTree(self, p, q):
        if not p or not q:
            return p is q
        # 值、左子树和右子树都必须相同
        return (p.val == q.val
                and self.isSameTree(p.left, q.left)
                and self.isSameTree(p.right, q.right))
