# 力扣已提供 ListNode 节点类型
class Solution:
    def partition(self, head, x):
        small = a = ListNode(0)
        large = b = ListNode(0)
        while head:
            # 先断开旧链接，防止拼接后产生环
            nxt = head.next
            head.next = None
            if head.val < x:
                a.next = head
                a = head
            else:
                b.next = head
                b = head
            head = nxt
        a.next = large.next
        return small.next
