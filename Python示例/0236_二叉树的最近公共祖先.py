# 力扣已提供 TreeNode 节点类型
class Solution:
    def lowestCommonAncestor(self, root, p, q):
        def find(node):
            if not node or node is p or node is q:
                return node
            left = find(node.left)
            right = find(node.right)
            # 两边都找到目标时，当前节点是分叉点
            if left and right:
                return node
            return left or right

        return find(root)
