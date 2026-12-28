# 力扣已提供 TreeNode 节点类型
class Solution:
    def pathSum(self, root, targetSum):
        counts = {0: 1}

        def dfs(node, total):
            if not node:
                return 0
            total += node.val
            ans = counts.get(total - targetSum, 0)
            counts[total] = counts.get(total, 0) + 1
            ans += dfs(node.left, total)
            ans += dfs(node.right, total)
            # 离开分支时撤销，兄弟分支不能共用这段路径
            counts[total] -= 1
            if counts[total] == 0:
                del counts[total]
            return ans

        return dfs(root, 0)
