# 力扣已提供 ListNode 节点类型
class Solution:
    def hasCycle(self, head):
        slow = fast = head
        while fast and fast.next:
            slow = slow.next
            fast = fast.next.next
            # 比较节点身份，不比较节点值
            if slow is fast:
                return True
        return False
