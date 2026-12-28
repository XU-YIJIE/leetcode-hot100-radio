# 力扣已提供 TreeNode 节点类型
class Solution:
    def inorderTraversal(self, root):
        stack, ans = [], []
        while root or stack:
            # 先走到最左边，返回时再处理根和右子树
            while root:
                stack.append(root)
                root = root.left
            root = stack.pop()
            ans.append(root.val)
            root = root.right
        return ans
