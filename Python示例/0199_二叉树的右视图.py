# 力扣已提供 TreeNode 节点类型
from collections import deque


class Solution:
    def rightSideView(self, root):
        if not root:
            return []
        q = deque([root])
        ans = []
        while q:
            for _ in range(len(q)):
                node = q.popleft()
                if node.left:
                    q.append(node.left)
                if node.right:
                    q.append(node.right)
            # 从左向右入队，最后取出的是这一层最右边的点
            ans.append(node.val)
        return ans
