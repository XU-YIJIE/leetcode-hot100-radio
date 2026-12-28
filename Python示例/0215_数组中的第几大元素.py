from heapq import heappush, heappop


class Solution:
    def findKthLargest(self, nums, k):
        heap = []
        for x in nums:
            heappush(heap, x)
            if len(heap) > k:
                heappop(heap)
        # 最大的 k 个数中，最小的就是第 k 大
        return heap[0]
