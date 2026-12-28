# 力扣已提供 ListNode 节点类型
class Solution:
    def reverseList(self, head):
        prev = None
        while head:
            # 先保存后继，再反向连接
            nxt = head.next
            head.next = prev
            prev, head = head, nxt
        return prev
