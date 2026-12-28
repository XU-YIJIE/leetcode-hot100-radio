# 力扣已提供 ListNode 节点类型
class Solution:
    def detectCycle(self, head):
        slow = fast = head
        while fast and fast.next:
            slow = slow.next
            fast = fast.next.next
            if slow is fast:
                # 一人回起点，接着同步走到入环处
                fast = head
                while fast is not slow:
                    fast = fast.next
                    slow = slow.next
                return slow
        return None
