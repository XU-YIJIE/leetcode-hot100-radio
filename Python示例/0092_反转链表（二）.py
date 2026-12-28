# 力扣已提供 ListNode 节点类型
class Solution:
    def reverseBetween(self, head, left, right):
        dummy = prev = ListNode(0, head)
        for _ in range(left - 1):
            prev = prev.next
        tail = prev.next
        for _ in range(right - left):
            # 把原首节点后面的节点摘下，插入区间最前
            node = tail.next
            tail.next = node.next
            node.next = prev.next
            prev.next = node
        return dummy.next
