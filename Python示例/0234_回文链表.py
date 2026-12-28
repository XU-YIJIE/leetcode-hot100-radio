# 力扣已提供 ListNode 节点类型
class Solution:
    def isPalindrome(self, head):
        def reverse(node):
            prev = None
            while node:
                nxt = node.next
                node.next = prev
                prev, node = node, nxt
            return prev

        if not head:
            return True
        slow = fast = head
        while fast.next and fast.next.next:
            slow = slow.next
            fast = fast.next.next

        half = reverse(slow.next)
        a, b = head, half
        ok = True
        while b:
            if a.val != b.val:
                ok = False
                break
            a, b = a.next, b.next
        # 无论是否回文，都恢复原链表
        slow.next = reverse(half)
        return ok
