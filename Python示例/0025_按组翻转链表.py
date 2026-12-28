# 力扣已提供 ListNode 节点类型
class Solution:
    def reverseKGroup(self, head, k):
        dummy = before = ListNode(0, head)
        while True:
            # 先检查这一组是否凑够 k 个节点
            end = before
            for _ in range(k):
                end = end.next
                if end is None:
                    return dummy.next

            start, after = before.next, end.next
            prev, node = after, start
            while node is not after:
                nxt = node.next
                node.next = prev
                prev, node = node, nxt
            before.next = end
            before = start
