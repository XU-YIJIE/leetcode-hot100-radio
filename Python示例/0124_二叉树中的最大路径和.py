# 力扣已提供 TreeNode 节点类型
class Solution:
    def maxPathSum(self, root):
        best = float("-inf")

        def gain(node):
            nonlocal best
            if not node:
                return 0
            a = max(0, gain(node.left))
            b = max(0, gain(node.right))
            # 在这里拐弯可以走两侧，向上传递只能选一侧
            best = max(best, node.val + a + b)
            return node.val + max(a, b)

        gain(root)
        return best
