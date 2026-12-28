# 力扣已提供 ListNode 节点类型
class Solution:
    def swapPairs(self, head):
        dummy = prev = ListNode(0, head)
        while prev.next and prev.next.next:
            a = prev.next
            b = a.next
            # 把 prev → a → b 改成 prev → b → a
            a.next = b.next
            b.next = a
            prev.next = b
            prev = a
        return dummy.next
