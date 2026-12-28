# 力扣已提供 ListNode 节点类型
class Solution:
    def mergeTwoLists(self, list1, list2):
        # 临时头节点不计入结果
        dummy = tail = ListNode(0)
        a, b = list1, list2
        while a and b:
            if a.val <= b.val:
                tail.next = a
                a = a.next
            else:
                tail.next = b
                b = b.next
            tail = tail.next
        tail.next = a or b
        return dummy.next
