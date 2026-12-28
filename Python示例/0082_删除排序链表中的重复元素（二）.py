# 力扣已提供 ListNode 节点类型
class Solution:
    def deleteDuplicates(self, head):
        dummy = prev = ListNode(0, head)
        while head:
            after = head.next
            while after and after.val == head.val:
                after = after.next
            # 整组只有一个节点时才保留
            if head.next is after:
                prev = head
            else:
                prev.next = after
            head = after
        return dummy.next
