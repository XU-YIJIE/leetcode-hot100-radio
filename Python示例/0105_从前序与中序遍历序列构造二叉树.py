# 力扣已提供 TreeNode 节点类型
class Solution:
    def buildTree(self, preorder, inorder):
        pos = {x: i for i, x in enumerate(inorder)}
        values = iter(preorder)

        def build(lo, hi):
            if lo >= hi:
                return None
            # 按前序取根，再用中序下标切分左右区间
            x = next(values)
            mid = pos[x]
            root = TreeNode(x)
            root.left = build(lo, mid)
            root.right = build(mid + 1, hi)
            return root

        return build(0, len(inorder))
