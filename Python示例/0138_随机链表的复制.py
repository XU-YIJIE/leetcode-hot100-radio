# 力扣已提供 Node 节点类型
class Solution:
    def copyRandomList(self, head):
        # 映射按原节点身份建立
        copies = {None: None}
        p = head
        while p:
            copies[p] = Node(p.val)
            p = p.next

        p = head
        while p:
            copies[p].next = copies[p.next]
            copies[p].random = copies[p.random]
            p = p.next
        return copies[head]
