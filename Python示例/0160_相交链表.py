# 力扣已提供 ListNode 节点类型
class Solution:
    def getIntersectionNode(self, headA, headB):
        a, b = headA, headB
        # 走到末尾就换到另一条链表，抵消长度差
        while a is not b:
            a = a.next if a else headB
            b = b.next if b else headA
        return a
