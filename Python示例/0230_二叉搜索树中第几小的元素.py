# 力扣已提供 TreeNode 节点类型
class Solution:
    def kthSmallest(self, root, k):
        stack = []
        while root or stack:
            while root:
                stack.append(root)
                root = root.left
            # 中序遍历第 k 次出栈时就能确定答案
            root = stack.pop()
            k -= 1
            if k == 0:
                return root.val
            root = root.right
