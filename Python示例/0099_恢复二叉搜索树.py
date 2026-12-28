# 力扣已提供 TreeNode 节点类型
class Solution:
    def recoverTree(self, root):
        stack = []
        prev = first = second = None
        while root or stack:
            while root:
                stack.append(root)
                root = root.left
            root = stack.pop()
            if prev and prev.val > root.val:
                # 第一次记较大节点，每次都更新较小节点
                if first is None:
                    first = prev
                second = root
            prev = root
            root = root.right
        first.val, second.val = second.val, first.val
