# 力扣已提供 ListNode 节点类型
from heapq import heappush, heappop


class Solution:
    def mergeKLists(self, lists):
        heap = []
        for i, node in enumerate(lists):
            if node:
                # 同值时比较链表编号，避免比较节点
                heappush(heap, (node.val, i, node))

        dummy = tail = ListNode(0)
        while heap:
            _, i, node = heappop(heap)
            tail.next = node
            tail = node
            nxt = node.next
            if nxt:
                heappush(heap, (nxt.val, i, nxt))
        return dummy.next
