# 力扣已提供 ListNode 节点类型
class Solution:
    def rotateRight(self, head, k):
        if not head or not head.next:
            return head
        n, tail = 1, head
        while tail.next:
            tail = tail.next
            n += 1
        k %= n
        if not k:
            return head
        # 先接成环，再找新尾节点断开
        tail.next = head
        for _ in range(n - k):
            tail = tail.next
        head = tail.next
        tail.next = None
        return head
