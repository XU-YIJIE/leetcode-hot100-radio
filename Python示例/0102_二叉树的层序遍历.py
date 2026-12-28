# 力扣已提供 TreeNode 节点类型
from collections import deque


class Solution:
    def levelOrder(self, root):
        if not root:
            return []
        q = deque([root])
        ans = []
        while q:
            layer = []
            # 固定本轮次数，下一层留到下一轮
            for _ in range(len(q)):
                node = q.popleft()
                layer.append(node.val)
                if node.left:
                    q.append(node.left)
                if node.right:
                    q.append(node.right)
            ans.append(layer)
        return ans
