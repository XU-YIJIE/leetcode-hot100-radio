# 力扣已提供 ListNode 节点类型
class Solution:
    def deleteDuplicates(self, head):
        cur = head
        while cur and cur.next:
            if cur.val == cur.next.val:
                # 删掉下一个后，当前值还可能继续重复
                cur.next = cur.next.next
            else:
                cur = cur.next
        return head
